# RowContract

Inspect a stream of parsed records before writing to a database. Keep a count of all bad records and a short, ordered sample of field errors without retaining rejected data. No runtime dependencies.

Add `{:row_contract, "~> 0.2.1"}` to the dependencies in mix.exs.

## A stock import

```elixir
rows = [%{"sku" => "001", "qty" => 0}, %{"sku" => "", "qty" => -2}, %{"qty" => 7}]
rules = [
  {"sku", fn s -> is_binary(s) and String.trim(s) != "" end},
  {"qty", fn n -> is_integer(n) and n >= 0 end}
]
rows |> RowContract.check(rules, 2) |> RowContract.summary(1)
# %{accepted: 1, rejected: 2, errors: [{3, [{"sku", :invalid}, {"qty", :invalid}]}]}
```

Row numbering starts at 2 to account for the heading. The second data record fails two checks but counts as one rejected row. The last record still counts even though the sample is full.

## Choosing rules

For a [backgammon](https://boardgammon.com/) practice journal, a pip count of zero can be a valid result. For a [chess](https://boardgammon.com/chess/) tournament file, round numbers usually start at one. If you combine both logs into a single value column, use a second column to name the measurement.

Run `mix run examples/practice.exs` to check five synthetic rows. The field checks catch a missing value before the range rule runs. The rule then rejects round zero and a negative pip count. Only the first rejected row appears in the sample, but the totals still include all three failures. Try changing round zero to one and updating the expected counts. No connection to either board is required.

## Integration details

Parse and convert numeric cells first. The library expects maps and does not split CSV text. Record numbers refer to parsed rows, so quoted newlines can make them differ from physical line numbers.

Use string keys for untrusted headings. An absent key always fails. To allow a present but blank value, write a predicate that accepts it. Use check directly to route accepted records to a transaction. Calling summary consumes the stream and does not save successful rows. A zero sample limit still counts every failure.

## Investigate a shipment discrepancy

A receiving system reports more units sent than ordered. Before blaming the
supplier, separate missing counts, negative counts and true over-shipments.
The last comparison only makes sense after both columns pass their own checks.

Run `mix deps.get` followed by `mix run examples/shipments.exs` in the package
directory. The example below also runs in an application with RowContract
installed. It includes a pattern match so unexpected totals fail loudly.

```elixir
alias RowContract.Audit

rows = [
  %{"ordered" => 4, "sent" => 0},
  %{"ordered" => 2, "sent" => 3},
  %{"ordered" => 2},
  %{"ordered" => 4, "sent" => -1},
  %{"ordered" => 1, "sent" => 3}
]

units = fn n -> is_integer(n) and n >= 0 end

report =
  rows
  |> RowContract.check([{"ordered", units}, {"sent", units}], 2)
  |> Audit.refine(within_order: &(&1["sent"] <= &1["ordered"]))
  |> Audit.report(2)

%{
  accepted: 1,
  rejected: 4,
  errors: [{3, [rule: :within_order]}, {4, [{"sent", :missing}]}],
  issues: %{{:rule, :within_order} => 2, {"sent", :missing} => 1, {"sent", :invalid} => 1}
} = report

IO.inspect(report, label: "Shipment audit")
```

| Record | Why it matters | Outcome |
|---|---|---|
| 2 | Nothing shipped yet | Accepted because zero is a real value |
| 3 | Three shipped against two ordered | First sample, within_order failed |
| 4 | No sent field | Second sample, missing field |
| 5 | Negative quantity | Counted as invalid after the sample filled |
| 6 | Another excess shipment | Raises the within_order total to two |

The supplier should investigate records 3 and 6. A missing field on record 4
may instead indicate a column mapping error. Grouping these causes under one
rejected count would obscure that distinction.

## Route good records without reading a file twice

When accepted rows need to reach a staging table, place a lazy tap ahead of
the terminal report. This small example prints only row numbers. Replace
the successful branch with a write to a temporary destination.

```elixir
stream = [%{id: 7}, %{}, %{id: 9}]
stream
|> RowContract.check([id: &is_integer/1])
|> Stream.each(fn
  {:ok, number, _row} -> IO.puts("stage record #{number}")
  {:error, _, _} -> :ok
end)
|> RowContract.Audit.report(0)
# Stages 1 and 3. The report still counts one missing id.
```

Do not commit a production batch until enumeration completes. A later
predicate or a file read may fail. In a retryable job use a stable import
identifier and record number so rerunning the batch cannot duplicate writes.

## API choices

| Function | Evaluation | Useful when |
|---|---|---|
| RowContract.check/3 | Lazy | A field must exist and pass a predicate |
| RowContract.Audit.refine/2 | Lazy | Several valid fields must agree |
| RowContract.summary/2 | Consumes results | Only totals and a few locations are needed |
| RowContract.Audit.report/2 | Consumes results | An operator needs a breakdown by issue |

One record can fail several predicates. The sum of issue counts may exceed
the rejected count. Every rule in a single refine call runs for an accepted
record. Chain two calls if the second group depends on the first succeeding.

A malformed record produces `:not_a_map`. A missing key and an explicit nil
are distinct. Predicates must return booleans. A raised exception propagates.
This catches misconfigured rules instead of discarding valid customer data.

## Cost and privacy

With a fixed rule set the report retains one counter per issue and up to
the requested number of samples. Use fixed field and rule names. Embedding
an identifier in a field name can both expose data and grow the counter map.
The accepted stream still contains original maps, so avoid logging it.
Use Enum.take before reporting if the source is infinite.

## Upgrading from 0.1

Existing pipelines keep their original behavior. Add Audit.refine after
check and replace summary with Audit.report only when the new issues map
is useful. Run `mix test` for unit tests and executable documentation.

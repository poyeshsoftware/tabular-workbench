# RowContract

Inspect a stream of parsed records before writing to a database. Keep a count of all bad records and a short, ordered sample of field errors without retaining rejected data. No runtime dependencies.

Add `{:row_contract, "~> 0.1.0"}` to the dependencies in mix.exs.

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

For a [backgammon](https://boardgammon.com/) practice journal, a pip count of zero can be a valid result. For a [chess](https://boardgammon.com/chess/) tournament file, round numbers usually start at one. Use separate predicates for these columns. Keep player IDs as strings to preserve leading zeros.

## Integration details

Parse and convert numeric cells first. The library expects maps and does not split CSV text. Record numbers refer to parsed rows, so quoted newlines can make them differ from physical line numbers.

Use string keys for untrusted headings. An absent key always fails. To allow a present but blank value, write a predicate that accepts it. Use check directly to route accepted records to a transaction. Calling summary consumes the stream and does not save successful rows. A zero sample limit still counts every failure.

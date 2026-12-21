# Run from the contract directory with mix run ../examples/dispatch/audit.exs
path = Path.join(__DIR__, "shipments.tsv")

rows =
  path
  |> File.stream!()
  |> Stream.drop(1)
  |> Stream.map(fn line ->
    [id, route, ordered, sent, _] = String.split(String.trim_trailing(line, "\n"), "\t")
    %{batch: id, route: route, ordered: String.to_integer(ordered), sent: String.to_integer(sent)}
  end)

qty = fn value -> is_integer(value) and value >= 0 end

report =
  rows
  |> RowContract.check([ordered: qty, sent: qty], 2)
  |> RowContract.Audit.refine(over_shipment: &(&1.sent <= &1.ordered))
  |> RowContract.Audit.report(5)

%{accepted: 5, rejected: 1, errors: [{4, [rule: :over_shipment]}]} = report
IO.inspect(report)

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

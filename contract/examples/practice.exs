# Synthetic rows from two handwritten logs. The same column has different units.
rows = [
  %{"kind" => "pips", "value" => 0},
  %{"kind" => "round", "value" => 0},
  %{"kind" => "round", "value" => 1},
  %{"kind" => "pips", "value" => -1},
  %{"kind" => "round"}
]

fields = [{"kind", &(&1 in ["pips", "round"])}, {"value", &is_integer/1}]
minimum = %{"pips" => 0, "round" => 1}

report =
  rows
  |> RowContract.check(fields, 1)
  |> RowContract.Audit.refine(
    in_range: fn row ->
      row["value"] >= Map.fetch!(minimum, row["kind"])
    end
  )
  |> RowContract.Audit.report(1)

%{
  accepted: 2,
  rejected: 3,
  errors: [{2, [rule: :in_range]}],
  issues: %{{:rule, :in_range} => 2, {"value", :missing} => 1}
} = report

IO.inspect(report, label: "Practice log")

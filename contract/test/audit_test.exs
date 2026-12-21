defmodule AuditTest do
  use ExUnit.Case
  alias RowContract.Audit
  doctest Audit

  test "row counts stay separate from issues" do
    results =
      RowContract.check(Stream.cycle([%{a: 1}]), [])
      |> Audit.refine(even: &(rem(&1.a, 2) == 0), zero: &(&1.a == 0))
      |> Enum.take(500)

    assert %{
             rejected: 500,
             issues: %{{:rule, :even} => 500, {:rule, :zero} => 500},
             errors: [{1, _}]
           } = Audit.report(results, 1)

    assert RowContract.summary(results, 1) == Map.delete(Audit.report(results, 1), :issues)
  end

  test "reject conflicting names and bad return values" do
    assert_raise ArgumentError, fn -> Audit.refine([], x: &is_map/1, x: &is_map/1) end

    assert_raise ArgumentError, fn ->
      Audit.refine([{:ok, 1, %{}}], bad: & &1) |> Enum.to_list()
    end
  end

  test "identity and empty reports" do
    assert Audit.report([]) == %{accepted: 0, rejected: 0, issues: %{}, errors: []}
    assert Enum.to_list(Audit.refine([{:ok, 7, %{}}], [])) == [{:ok, 7, %{}}]
  end
end

defmodule RowContractTest do
  use ExUnit.Case
  doctest RowContract
  @rules [{"n", &Kernel.is_integer/1}]
  test "missing and explicit nil differ" do
    assert RowContract.check([%{}, %{"n" => nil}, :bad], @rules, 2) |> Enum.to_list() ==
             [
               {:error, 2, [{"n", :missing}]},
               {:error, 3, [{"n", :invalid}]},
               {:error, 4, [:not_a_map]}
             ]
  end

  test "counts rejected rows once and bounds the report" do
    rows = Stream.map(1..10000, fn i -> if rem(i, 2) == 0, do: %{"n" => i}, else: %{} end)
    results = RowContract.check(rows, @rules)

    assert %{accepted: 5000, rejected: 5000, errors: [{1, _}, {3, _}]} =
             RowContract.summary(results, 2)

    assert RowContract.summary(results, 0).errors == []
  end

  test "lazy with explicit predicate failures" do
    assert Enum.take(RowContract.check(Stream.cycle([%{"n" => 0}]), @rules), 1) == [
             {:ok, 1, %{"n" => 0}}
           ]

    assert_raise ArgumentError, fn -> RowContract.check([%{a: 1}], a: & &1) |> Enum.to_list() end
  end
end

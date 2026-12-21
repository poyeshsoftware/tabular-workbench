defmodule RowContract.Audit do
  @moduledoc """
  Add named row-wide checks after field validation, then count failures in a
  single pass. The report never includes cell values unless a caller puts
  those values into a rule name. Use fixed identifiers.

  ## Required fields and dependent checks

  A check such as "finish must follow start" assumes both timestamps are
  valid. Pass the records through RowContract.check/3 first. This module
  forwards any rejected result without evaluating dependent predicates.

      iex> results = RowContract.check([%{min: 3, max: 1}, %{}], [min: &is_integer/1, max: &is_integer/1])
      iex> results |> RowContract.Audit.refine(ordered: &(&1.min <= &1.max)) |> Enum.to_list()
      [{:error, 1, [{:rule, :ordered}]}, {:error, 2, [min: :missing, max: :missing]}]
  """

  @doc """
  Evaluate each predicate on accepted maps in declaration order. Names must
  be unique atoms. The result remains lazy. Returning a non-boolean or
  raising in a predicate stops enumeration so programming errors stay visible.
  """
  def refine(results, rules) when is_list(rules) do
    unless Keyword.keyword?(rules) and Enum.all?(rules, fn {_, f} -> is_function(f, 1) end) and
             length(Enum.uniq(Keyword.keys(rules))) == length(rules) do
      raise ArgumentError, "expected uniquely named unary predicates"
    end

    Stream.map(results, fn
      {:error, _, _} = rejected ->
        rejected

      {:ok, n, row} = accepted ->
        failures =
          Enum.flat_map(rules, fn {name, f} ->
            case f.(row) do
              true -> []
              false -> [{:rule, name}]
              _ -> raise ArgumentError, "row rule must return a boolean"
            end
          end)

        if failures == [], do: accepted, else: {:error, n, failures}
    end)
  end

  @doc """
  Consume a finite stream, counting issue occurrences and rejected rows
  separately. Keep only the first limit errors. Zero disables samples.

      iex> RowContract.check([%{}, %{}, %{id: 4}], id: &is_integer/1) |> RowContract.Audit.report(0)
      %{accepted: 1, rejected: 2, errors: [], issues: %{{:id, :missing} => 2}}
  """
  def report(results, limit \\ 10) when is_integer(limit) and limit >= 0 do
    Enum.reduce(results, %{accepted: 0, rejected: 0, errors: [], issues: %{}}, fn
      {:ok, _, _}, acc ->
        %{acc | accepted: acc.accepted + 1}

      {:error, n, problems}, acc ->
        counts =
          Enum.reduce(problems, acc.issues, fn problem, m ->
            Map.update(m, problem, 1, &(&1 + 1))
          end)

        sample = if acc.rejected < limit, do: [{n, problems} | acc.errors], else: acc.errors
        %{acc | rejected: acc.rejected + 1, issues: counts, errors: sample}
    end)
    |> Map.update!(:errors, &Enum.reverse/1)
  end
end

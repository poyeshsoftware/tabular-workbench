defmodule RowContract do
  @moduledoc """
  Validate parsed maps lazily without converting external headings into atoms.

  Each rule is a pair of a field key and a unary boolean predicate. Absent
  fields fail without calling the predicate. Present nil values go through
  the predicate. Exceptions from predicates propagate to the caller.
  """
  @type rule :: {term(), (term() -> boolean())}
  @type issue :: {:rule, atom()} | {term(), :missing | :invalid} | :not_a_map
  @type result :: {:ok, pos_integer(), map()} | {:error, pos_integer(), [issue()]}

  @doc """
  Stream one tagged result per input record, starting at the specified number.
  Error results contain field names only, never rejected values.

      iex> RowContract.check([%{"id" => 0}], [{"id", &is_binary/1}], 2) |> Enum.to_list()
      [{:error, 2, [{"id", :invalid}]}]
  """
  @spec check(Enumerable.t(), [rule()], pos_integer()) :: Enumerable.t()
  def check(rows, rules, start \\ 1) when is_list(rules) and is_integer(start) and start > 0 do
    Enum.each(rules, fn
      {_, f} when is_function(f, 1) -> :ok
      _ -> raise ArgumentError, "expected {field, unary predicate}"
    end)

    rows
    |> Stream.with_index(start)
    |> Stream.map(fn
      {row, n} when is_map(row) ->
        issues =
          Enum.flat_map(rules, fn {key, f} ->
            case Map.fetch(row, key) do
              :error ->
                [{key, :missing}]

              {:ok, value} ->
                case f.(value) do
                  true -> []
                  false -> [{key, :invalid}]
                  _ -> raise ArgumentError, "predicate must return true or false"
                end
            end
          end)

        if issues == [], do: {:ok, n, row}, else: {:error, n, issues}

      {_, n} ->
        {:error, n, [:not_a_map]}
    end)
  end

  @doc "Count all results from check/3 and retain at most limit failing rows in input order."
  @spec summary(Enumerable.t(), non_neg_integer()) :: map()
  def summary(results, limit \\ 10) when is_integer(limit) and limit >= 0 do
    {good, bad, errors} =
      Enum.reduce(results, {0, 0, []}, fn
        {:ok, _, _}, {g, b, e} ->
          {g + 1, b, e}

        {:error, n, issues}, {g, b, e} ->
          {g, b + 1, if(b < limit, do: [{n, issues} | e], else: e)}
      end)

    %{accepted: good, rejected: bad, errors: Enum.reverse(errors)}
  end
end

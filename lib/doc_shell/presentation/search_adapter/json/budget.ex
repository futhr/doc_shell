defmodule DocShell.Presentation.SearchAdapter.JSON.Budget do
  @moduledoc false

  alias DocShell.Presentation.{Limits, SiteSearchEntry}

  @envelope_bytes byte_size(~s({"records":[],"schema_version":"doc-shell-search/v1"}))
  @escaped_bytes Enum.map([?", ?\\ | Enum.to_list(0..31)], &<<&1>>)

  # Iterate the actual map so that a limit error reports the same
  # first overrun as a normal struct walk on this VM.
  @fields SiteSearchEntry.__struct__() |> Map.from_struct() |> Map.keys()
  @key_widths Map.new(@fields, fn key -> {key, 2 + byte_size(Atom.to_string(key))} end)
  @record_size length(@fields) + 1
  @record_delimiters 2 + (length(@fields) - 1)

  @doc false
  @spec admit(term(), Limits.t(), [atom()]) :: :ok | {:error, term()}
  def admit(records, limits, resources) do
    ceiling = resources |> Enum.map(&Map.get(limits, &1, 0)) |> Enum.min(fn -> 0 end)
    budget = %{limits: limits, resources: resources, ceiling: ceiling, pattern: nil}
    minimum = count(records, budget)

    unless guaranteed_fit?(minimum, ceiling) do
      count(records, %{budget | pattern: :binary.compile_pattern(@escaped_bytes)})
    end

    :ok
  catch
    {:budget_error, error} -> {:error, error}
  end

  # At worst a control byte becomes a six-byte JSON escape. Including
  # syntax in the upper bound only sends more cases to the exact pass.
  @doc false
  @spec guaranteed_fit?(non_neg_integer(), pos_integer()) :: boolean()
  def guaranteed_fit?(minimum, ceiling), do: minimum * 6 <= ceiling

  @doc false
  @spec escape_cost(byte()) :: 0 | 1 | 5
  def escape_cost(byte) do
    cond do
      byte in [?", ?\\, 8, 9, 10, 12, 13] -> 1
      byte < 32 -> 5
      true -> 0
    end
  end

  defp count(records, budget) do
    start = check(@envelope_bytes, budget)
    records(records, start, @record_delimiters, budget)
  end

  defp records([], bytes, _, _), do: bytes

  defp records([%SiteSearchEntry{} = record | rest], bytes, delimiters, budget)
       when map_size(record) == @record_size do
    bytes = check(bytes + delimiters, budget)
    fields = Map.from_struct(record)
    total = Enum.reduce(fields, bytes, &field(&1, &2, budget))
    records(rest, total, @record_delimiters + 1, budget)
  end

  defp records(_, _, _, _), do: invalid()

  defp field({key, value}, bytes, budget) when is_map_key(@key_widths, key) do
    # Charge the colon and the quoted ASCII key separately for tight limits.
    bytes = check(bytes + 1, budget)
    value(value, check(bytes + Map.fetch!(@key_widths, key), budget), budget)
  end

  defp field(_, _, _), do: invalid()

  defp value(value, bytes, budget) when is_binary(value), do: string(value, bytes, budget)
  defp value(nil, bytes, budget), do: check(bytes + 4, budget)

  defp value(values, bytes, budget) when is_list(values),
    do: strings(values, check(bytes + 2, budget), 0, budget)

  defp value(_, _, _), do: invalid()

  defp strings([], bytes, _, _), do: bytes

  defp strings([value | rest], bytes, comma, budget) when is_binary(value) do
    bytes = string(value, check(bytes + comma, budget), budget)
    strings(rest, bytes, 1, budget)
  end

  defp strings(_, _, _, _), do: invalid()

  defp string(value, bytes, budget) do
    total = check(bytes + 2 + byte_size(value), budget)
    if is_nil(budget.pattern), do: total, else: escaped(value, 0, total, budget)
  end

  defp escaped(value, offset, bytes, budget) when offset < byte_size(value) do
    case :binary.match(value, budget.pattern, scope: {offset, byte_size(value) - offset}) do
      {position, 1} ->
        extra = escape_cost(:binary.at(value, position))
        escaped(value, position + 1, check(bytes + extra, budget), budget)

      :nomatch ->
        bytes
    end
  end

  defp escaped(_, _, bytes, _), do: bytes

  defp check(bytes, %{ceiling: ceiling}) when bytes <= ceiling, do: bytes

  defp check(bytes, budget) do
    # A single addition may cross both ceilings. Report them in caller order.
    Enum.each(budget.resources, fn resource ->
      case Limits.check(budget.limits, resource, bytes) do
        :ok -> :ok
        {:error, error} -> throw({:budget_error, error})
      end
    end)

    bytes
  end

  @spec invalid() :: no_return()
  defp invalid, do: throw({:budget_error, :invalid_search_records})
end

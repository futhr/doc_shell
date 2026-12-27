defmodule DocShell.Presentation.SearchAdapter.JSON.EncodedLimitTest do
  @moduledoc false

  use ExUnit.Case, async: true

  alias DocShell.Presentation.{Limits, SiteSearchEntry}
  alias DocShell.Presentation.SearchAdapter.JSON.Budget

  test "the byte limit includes escapes, commas and the search envelope" do
    alphabet = ["a", "🤝", "\"", "\\", "é", "<"] ++ Enum.map(0..31, &<<&1>>)

    for a <- alphabet, b <- alphabet do
      record =
        struct!(SiteSearchEntry,
          id: "s01",
          page_id: "p01",
          route: "route",
          title: a,
          text: a <> b,
          locale: "en",
          kind: "page",
          collection: "items",
          version: "0",
          tags: [b]
        )

      records = [record, %{record | id: "s02", text: b <> a}]

      size =
        byte_size(
          Jason.encode!(%{
            schema_version: "doc-shell-search/v1",
            records: Enum.map(records, &Map.from_struct/1)
          })
        )

      {:ok, exact} = Limits.new(max_file_bytes: size)
      {:ok, short} = Limits.new(max_file_bytes: size - 1)
      assert :ok = Budget.admit(records, exact, [:max_file_bytes])
      assert {:error, _} = Budget.admit(records, short, [:max_file_bytes])
    end
  end
end

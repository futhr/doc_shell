defmodule DocShell.Presentation.SearchAdapter.JSONTest do
  @moduledoc false
  use ExUnit.Case, async: true
  use ExUnitProperties

  alias DocShell.Json.Canonical
  alias DocShell.Presentation.SearchAdapter.JSON
  alias DocShell.Presentation.SiteSearchEntry

  property "native corpus admission matches canonical escaped bytes at the boundary" do
    check all(text <- string(:utf8, max_length: 40)) do
      records = [%{record() | title: text, section: text, audience: [text], tags: [text]}]
      {:ok, expected} = Canonical.encode(envelope(records))
      maximum = byte_size(expected)

      assert {:ok, output} = JSON.build(records, limits: [max_file_bytes: maximum])
      assert hd(output.assets).bytes == expected

      assert {:error, {:site_limit, :max_file_bytes, ^maximum, smaller}} =
               JSON.build(records, limits: [max_file_bytes: maximum - 1])

      assert smaller == maximum - 1
      assert {:ok, ^records} = JSON.query(records, "", %{}, limits: [max_file_bytes: maximum])
    end
  end

  test "matching uses context-free lowercase and breaks ties by UTF-8 bytes" do
    records =
      for {route, id} <- [{"/z/", "🍎"}, {"/z/", "\uE000"}, {"/a/", "a"}, {"/Z/", "A"}] do
        %{record() | route: route, id: id, title: "ΟΣ", text: "Cafe\u0301"}
      end

    for query <- ["", "σ", "ΟΣ", "CAFÉ"] do
      assert {:ok, matches} = JSON.query(records, query)
      assert Enum.map(matches, & &1.id) == ["A", "a", "\uE000", "🍎"]
    end

    assert {:ok, []} = JSON.query(records, "ς")
  end

  test "every emitted metadata field contributes to admission" do
    {:ok, baseline} = Canonical.encode(envelope([record()]))
    maximum = byte_size(baseline) + 128
    text = String.duplicate("x", 256)

    for field <- [:title, :text, :section, :status, :tags, :audience] do
      value = if field in [:tags, :audience], do: [text], else: text
      records = [Map.put(record(), field, value)]

      assert {:error, {:site_limit, :max_file_bytes, observed, ^maximum}} =
               JSON.build(records, limits: [max_file_bytes: maximum])

      assert observed > maximum

      assert {:error, {:site_limit, :max_file_bytes, _, ^maximum}} =
               JSON.query(records, "", %{locale: "not-selected"},
                 limits: [max_file_bytes: maximum]
               )
    end
  end

  test "the worst-case escape expansion requires all six bytes" do
    records = [%{record() | text: String.duplicate(<<0>>, 4096)}]
    {:ok, actual} = Canonical.encode(envelope(records))
    limit = 5 * (byte_size(actual) - 5 * 4096)
    assert limit < byte_size(actual)

    assert {:error, {:site_limit, :max_file_bytes, n, ^limit}} =
             JSON.query(records, "", %{}, limits: [max_file_bytes: limit])

    assert n > limit
  end

  test "small admitted limits refuse before repeated UTF-8 validation" do
    records = [%{record() | title: String.duplicate("x", 1024), text: <<255>>}]

    assert {:error, {:site_limit, :max_file_bytes, _, 512}} =
             JSON.build(records, limits: [max_file_bytes: 512])

    assert {:error, {:site_limit, :max_file_bytes, _, 512}} =
             JSON.query(records, "", %{}, limits: [max_file_bytes: 512])
  end

  test "query admission has a finite default even for empty or filtered-out queries" do
    records = List.duplicate(%{record() | title: String.duplicate("x", 65_536)}, 513)

    for filters <- [%{}, %{locale: "not-selected"}] do
      refused? =
        case JSON.query(records, "", filters) do
          {:error, {:site_limit, :max_file_bytes, _, 33_554_432}} -> true
          _ -> false
        end

      assert refused?, "the default query admission accepted an oversized represented corpus"
    end
  end

  test "escaping and aggregate output budgets are checked without changing search bytes" do
    records = [%{record() | title: String.duplicate(<<0>>, 100)}]
    {:ok, bytes} = Canonical.encode(envelope(records))
    maximum = byte_size(bytes)

    assert {:error, {:site_limit, :max_file_bytes, _, 500}} =
             JSON.build(records, limits: [max_file_bytes: 500])

    assert {:error, {:site_limit, :max_output_bytes, ^maximum, smaller}} =
             JSON.build(records, limits: [max_output_bytes: maximum - 1])

    assert smaller == maximum - 1

    assert {:ok, output} =
             JSON.build(records, path: "index/custom.json", limits: [max_file_bytes: maximum])

    assert hd(output.assets).path == "index/custom.json"
    assert hd(output.assets).bytes == bytes
  end

  test "explicit raised limits retain query ordering and existing filter arguments" do
    records = [
      %{record() | id: "two", route: "/two/", title: "Term in title"},
      %{record() | id: "one", route: "/one/", title: "Other", text: "term in text"}
    ]

    assert {:ok, ordered} = JSON.query(records, "term", locale: "en")
    assert Enum.map(ordered, & &1.id) == ["two", "one"]

    assert {:ok, ^ordered} =
             JSON.query(records, "term", %{locale: "en"}, limits: [max_file_bytes: 1_000_000])

    assert {:error, {:invalid_search_filters, _}} = JSON.query(records, "", limits: [])
  end

  test "a struct tag does not authorize missing, replaced or extra field names" do
    for field <- Map.keys(Map.from_struct(record())),
        changed <- [
          Map.delete(record(), field),
          Map.put(record(), :other, "extra"),
          record() |> Map.delete(field) |> Map.put(:other, "replacement")
        ] do
      assert {:error, :invalid_search_records} = JSON.build([changed])
      assert {:error, :invalid_search_records} = JSON.query([changed], "")
    end
  end

  test "only public unambiguous keys and valid strings can filter a corpus" do
    for filters <- [
          %{{:locale} => "en"},
          %{"locale" => "fr", locale: "en"},
          %{audience: [<<255>>]},
          %{audience: ["one" | :invalid]}
        ] do
      assert {:error, {:invalid_search_filters, ^filters}} = JSON.query([record()], "", filters)
    end

    entry = %{record() | locale: "en"}
    assert {:ok, [^entry]} = JSON.query([entry], "", %{"locale" => "en"})
    assert {:ok, [^entry]} = JSON.query([entry], "", locale: "fr", locale: "en")
  end

  test "invalid limits, unsupported options and malformed optional fields return checked errors" do
    for limits <- [[max_file_bytes: 0], [max_file_bytes: :infinity], :invalid] do
      assert {:error, {:invalid_presentation_limits, ^limits}} =
               JSON.build([record()], limits: limits)
    end

    assert {:error, {:invalid_search_options, [path: "ignored.json"]}} =
             JSON.query([record()], "", %{}, path: "ignored.json")

    for record <- [
          %{record() | section: %{}},
          %{record() | status: 42},
          %{record() | audience: [["nested"]]},
          %{record() | audience: ["valid" | "improper"]},
          %{record() | tags: [<<255>>]}
        ] do
      assert {:error, :invalid_search_records} = JSON.build([record])
      assert {:error, :invalid_search_records} = JSON.query([record], "")
    end
  end

  defp envelope(records), do: %{"schema_version" => "doc-shell-search/v1", "records" => records}

  defp record do
    %SiteSearchEntry{
      id: "doc",
      page_id: "doc",
      route: "/doc/",
      title: "Title",
      text: "Text",
      locale: "en",
      kind: "guide",
      collection: "fixture",
      version: "1"
    }
  end
end

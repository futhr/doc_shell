defmodule DocShell.Presentation.StaticGenerator do
  @moduledoc """
  Builds navigation, search, and content indexes from extracted entries.

  This is the default `DocShell.Presentation.Source` — the one
  `DocShell.Build` uses unless a host substitutes its own. It takes the flat
  list of entries the extractors produced and derives the three indexes a
  documentation site needs:

    * **navigation** — one `DocShell.Presentation.NavigationItem` per entry,
      sorted by kind, title, then ID, so modules, guides, notebooks, and release notes group
      together and each group reads alphabetically.
    * **search** — one `DocShell.Presentation.SearchEntry` per entry, with the
      document flattened to plain text and optional precomputed tokens.
    * **content** — a map from entry id to its AST nodes, so a renderer can
      load one page without parsing the whole set.

  ## Module members

  A module's navigation item does not carry its members' documentation, which
  for a large application can be most of the documentation there is. Its
  `meta["members"]` lists one reference per member that is not `@doc false`:

      %{"id" => "function:run/1", "title" => "run/1", "anchor" => "run/1", "kind" => "function"}

  `anchor` follows ExDoc's fragment convention (`t:` for types, `c:` for
  callbacks), so a renderer can link to the member on the module's page. The
  documentation itself is in `modules.json`. A module whose `members` value is
  not a list of name/arity records fails projection with an error naming the
  module. Other kinds keep their metadata unchanged.

  ## Deliberately flat

  Every navigation item comes back with no children. That is not an omission:
  DocShell has no way to know whether your guides should nest under a section,
  whether modules should group by namespace, or whether the tree should follow
  the file layout at all. Those are product decisions, and a package that
  guessed at them would be wrong for most hosts and hard to override for the
  rest.

  A host that wants structure has two options: reshape the flat list after
  `DocShell.Build.run/1` returns it, or implement
  `DocShell.Presentation.GraphProjector` and own categorization outright.

  ## Paths

  Entry paths default to `/docs/{kind}/{id}`, which is a placeholder more than
  a recommendation. Hosts routing documentation anywhere else pass a
  `:path_builder` function:

      StaticGenerator.project(
        entries: entries,
        path_builder: fn entry -> "/handbook/" <> entry["id"] end
      )

  The same function builds both navigation and search paths, so a search
  result and a nav link can never disagree about where a document lives.

  ## Empty entries

  Entries with no content are dropped. `DocShell.Generate.ExDoc` returns every
  module it can read, including ones marked `@moduledoc false`, because
  coverage reporting needs them — but a navigation tree listing every internal
  module as a blank page helps nobody. `skip_empty: false` keeps them.

  ## Search text

  Search content preserves inline text adjacency and separates block elements,
  which means code blocks, table cells, and link text are all searchable and
  no markup leaks into the index.

  `tokens` defaults to `[]`. With `search_tokens: true`, the same text is
  downcased and split on non-alphanumeric runs. Enable this when the host's
  search backend needs precomputed tokens.

  `search_members: true` adds module member names/arities, signatures and parsed
  documentation to the containing page's search text. It does not create member
  routes or change content ASTs, and does not override `skip_empty`. Malformed
  member records/Markdown return an error tagged with the module ID. The default
  stays `false` so existing search payloads and extraction cost are unchanged.

  ## Options

    * `:entries` — the extracted entries to project; defaults to `[]`
    * `:path_builder` — a function from entry to path; defaults to
      `default_path/1`
    * `:skip_empty` — drop entries with no content; defaults to `true`
    * `:search_tokens` — populate `SearchEntry.tokens`; defaults to `false`
    * `:search_members` — include module member text; defaults to `false`
  """

  @behaviour DocShell.Presentation.Source

  alias DocShell.Presentation.NavigationItem
  alias DocShell.Presentation.SearchEntry

  @default_path_builder &__MODULE__.default_path/1

  @impl DocShell.Presentation.Source
  def project(opts) do
    entries = Keyword.get(opts, :entries, [])

    settings = %{
      path_builder: Keyword.get(opts, :path_builder) || @default_path_builder,
      skip_empty: Keyword.get(opts, :skip_empty, true),
      search_tokens: Keyword.get(opts, :search_tokens, false),
      search_members: Keyword.get(opts, :search_members, false)
    }

    case is_list(entries) do
      true ->
        with :ok <- DocShell.Presentation.Source.validate_ids(entries) do
          project_entries(entries, settings)
        end

      false ->
        {:error, :entries_must_be_a_list}
    end
  end

  @doc """
  Returns the fallback path for an entry: `/docs/{kind}/{id}`.

  Public so a host writing its own `:path_builder` can fall back to it for
  kinds it does not handle specially.

  ## Examples

      iex> DocShell.Presentation.StaticGenerator.default_path(%{"kind" => "guide", "id" => "intro"})
      "/docs/guide/intro"
  """
  @spec default_path(map()) :: String.t()
  def default_path(entry) do
    kind = URI.encode(to_string(entry["kind"]), &URI.char_unreserved?/1)
    id = URI.encode(to_string(entry["id"]), &URI.char_unreserved?/1)
    "/docs/#{kind}/#{id}"
  end

  defp project_entries(entries, settings) do
    sorted =
      entries
      |> reject_empty(settings.skip_empty)
      |> Enum.sort_by(&{&1["kind"], &1["title"], &1["id"]})

    with {:ok, pairs} <- project_indexes(sorted, settings, []) do
      {navigation, search} = Enum.unzip(pairs)

      {:ok,
       %{
         schema_version: DocShell.schema_version(),
         navigation: navigation,
         search: search,
         content: Map.new(sorted, &{&1["id"], &1["ast"] || []})
       }}
    end
  end

  defp project_indexes([], _, pairs), do: {:ok, Enum.reverse(pairs)}

  defp project_indexes([entry | rest], settings, pairs) do
    with {:ok, content} <- search_text(entry, settings.search_members),
         {:ok, meta} <- navigation_meta(entry) do
      path = settings.path_builder.(entry)
      pair = {navigation(entry, path, meta), search(entry, path, content, settings)}
      project_indexes(rest, settings, [pair | pairs])
    end
  end

  defp reject_empty(entries, false), do: entries
  defp reject_empty(entries, true), do: Enum.reject(entries, &(&1["ast"] in [nil, []]))

  defp navigation(entry, path, meta) do
    %NavigationItem{
      id: entry["id"],
      title: entry["title"],
      path: path,
      kind: entry["kind"],
      meta: meta
    }
  end

  defp navigation_meta(%{"kind" => "module", "meta" => %{"members" => members} = meta} = entry) do
    case member_refs(members, []) do
      {:ok, refs} -> {:ok, Map.put(meta, "members", refs)}
      {:error, reason} -> {:error, {:invalid_navigation_member, entry["id"], reason}}
    end
  end

  defp navigation_meta(entry), do: {:ok, entry["meta"] || %{}}

  defp member_refs([], refs), do: {:ok, Enum.reverse(refs)}
  defp member_refs([%{"doc_state" => "hidden"} | rest], refs), do: member_refs(rest, refs)

  defp member_refs([%{"name" => name, "arity" => arity} = member | rest], refs)
       when is_binary(name) and name != "" and is_integer(arity) and arity >= 0 do
    case Map.get(member, "kind") do
      kind when is_nil(kind) or (is_binary(kind) and kind != "") ->
        member_refs(rest, [member_ref(kind, "#{name}/#{arity}") | refs])

      _ ->
        {:error, {:invalid_member, member}}
    end
  end

  defp member_refs([member | _], _), do: {:error, {:invalid_member, member}}
  defp member_refs(_, _), do: {:error, :invalid_members}

  defp member_ref(nil, title),
    do: %{"id" => title, "title" => title, "anchor" => title, "kind" => nil}

  defp member_ref(kind, title) do
    %{
      "id" => kind <> ":" <> title,
      "title" => title,
      "anchor" => anchor_prefix(kind) <> title,
      "kind" => kind
    }
  end

  defp anchor_prefix("type"), do: "t:"
  defp anchor_prefix(kind) when kind in ["callback", "macrocallback"], do: "c:"
  defp anchor_prefix(_), do: ""

  defp search(entry, path, content, settings) do
    meta = entry["meta"] || %{}

    %SearchEntry{
      id: entry["id"],
      title: entry["title"],
      content: content,
      path: path,
      kind: entry["kind"],
      tokens: tokenize(content, settings.search_tokens),
      audience: meta["audience"],
      locale: meta["locale"]
    }
  end

  defp search_text(%{"kind" => "module"} = entry, true) do
    members =
      case entry["meta"] do
        nil -> []
        meta when is_map(meta) -> Map.get(meta, "members", [])
        _ -> :invalid_metadata
      end

    case member_texts(members) do
      {:ok, text} -> {:ok, String.trim(ast_text(entry["ast"] || []) <> "\n" <> text)}
      {:error, reason} -> {:error, {:invalid_search_member, entry["id"], reason}}
    end
  end

  defp search_text(entry, _), do: {:ok, String.trim(ast_text(entry["ast"] || []))}

  defp member_texts(members) when is_list(members) do
    if DocShell.Json.valid?(members),
      do: collect_members(members, []),
      else: {:error, :invalid_members}
  end

  defp member_texts(_), do: {:error, :invalid_members}
  defp collect_members([], acc), do: {:ok, acc |> Enum.reverse() |> Enum.join("\n")}

  defp collect_members([member | rest], acc) do
    with {:ok, text} <- member_text(member), do: collect_members(rest, [text | acc])
  end

  defp member_text(%{"name" => name, "arity" => arity, "signatures" => signatures, "doc" => doc})
       when is_binary(name) and name != "" and is_integer(arity) and arity >= 0 and
              is_list(signatures) and is_binary(doc) do
    with true <- Enum.all?(signatures, &is_binary/1),
         {:ok, ast} <- DocShell.Ast.from_markdown(doc) do
      {:ok, Enum.join(["#{name}/#{arity}" | signatures] ++ [ast_text(ast)], "\n")}
    else
      false -> {:error, :invalid_signatures}
      {:error, reason} -> {:error, {name, reason}}
    end
  end

  defp member_text(_), do: {:error, :invalid_member}

  defp tokenize(_, false), do: []

  defp tokenize(content, true) do
    content
    |> String.downcase()
    |> String.split(~r/[^[:alnum:]_]+/u, trim: true)
  end

  @block_tags ~w(address article aside blockquote dd div dl dt figcaption figure footer
                  form h1 h2 h3 h4 h5 h6 header hr li main nav ol p pre section table td th tr ul)

  defp ast_text(nodes), do: :erlang.iolist_to_binary(text_parts(nodes))

  defp text_parts(nodes) when is_list(nodes), do: Enum.map(nodes, &text_parts/1)
  defp text_parts(%{"tag" => "br"}), do: "\n"
  defp text_parts(%{"tag" => "img", "attrs" => attrs}), do: to_string(Map.get(attrs, "alt", ""))

  defp text_parts(%{"tag" => tag, "content" => content}) when tag in @block_tags,
    do: [text_parts(content), "\n"]

  defp text_parts(%{"content" => content}), do: text_parts(content)
  defp text_parts(text) when is_binary(text), do: text
  defp text_parts(_), do: ""
end

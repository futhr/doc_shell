defmodule DocShell.Presentation.StaticGenerator do
  @moduledoc """
  Builds flat navigation, search records and a content index from extracted
  entries. This is the default `DocShell.Presentation.Source` for `DocShell.Build`.

  Pass the list of documents in `:entries` (default `[]`). Projection checks
  IDs before filtering, so even an empty document must have a unique ID.
  By default it omits entries whose AST is missing or empty. Pass
  `skip_empty: false` to keep them.

  Each remaining entry produces a `DocShell.Presentation.NavigationItem` and a
  `DocShell.Presentation.SearchEntry`, ordered by kind, title and ID. The
  `:content` map stores AST nodes by ID. For nested navigation, group the
  returned items or provide a `DocShell.Presentation.GraphProjector`.

  ## Paths

  `default_path/1` encodes the kind and ID as separate URL segments. A custom
  `:path_builder` runs once per included entry. Navigation and search share
  its result.

      StaticGenerator.project(
        entries: entries,
        path_builder: fn entry ->
          "/handbook/" <> URI.encode(entry["id"], &URI.char_unreserved?/1)
        end
      )

  ## Module members

  A module's `meta["members"]` in navigation contains one reference per
  visible member. Read the documentation itself from `modules.json`.

      %{"id" => "function:run/1", "title" => "run/1", "anchor" => "run/1", "kind" => "function"}

  Anchors follow ExDoc's fragment convention, with `t:` for types and `c:` for
  callbacks and macrocallbacks. Hidden members are omitted. Invalid member
  records return an error identifying the module. Other document kinds keep
  their metadata unchanged.

  ## Search text

  Inline formatting keeps adjacent text together. Block elements and line breaks
  separate text, and images contribute their alt text. Tokens default to `[]`.
  With `search_tokens: true` the generator lowercases the text and splits it
  into runs of letters, digits and underscores.

  Set `search_members: true` to include member names, arities, signatures and
  parsed documentation in the module's search text. The default is `false`.
  This option leaves routes and content ASTs unchanged. Empty entries are
  filtered before member search, so use `skip_empty: false` to index members
  of modules without a body. Invalid member Markdown returns an error naming
  the module.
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

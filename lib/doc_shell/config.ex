defmodule DocShell.Config do
  @moduledoc """
  Resolves build settings from per-call options, host config, and defaults.

  Three layers, highest precedence first:

    1. options passed to `DocShell.Build.run/1`
    2. the host's `config :doc_shell` application environment
    3. the package defaults below

  The defaults are Elixir literals in this module rather than entries in a
  `config/config.exs`, because a library's config files are never loaded by the
  projects that depend on it — only its own build reads them. Keeping defaults
  in code is what makes `DocShell.Build.run()` with no arguments produce a
  valid artifact tree in a project that has configured nothing.

  ## Keys

  | Key | Default | Purpose |
  | --- | --- | --- |
  | `:modules` | `[]` | Modules to document. `mix doc_shell.build` fills this from the application spec. |
  | `:collection` | unset | Immutable source descriptor used to emit a site-ready `collection.json`. |
  | `:guide_bases` | `["guides"]` | Directories searched recursively for Markdown guides. |
  | `:changelog_source` | `DocShell.Generate.Changelog.Sources.MarkdownFile` | Source adapter for changelog/release-note entries; set `nil` or `false` to disable. |
  | `:changelog_options` | `[]` | Options passed to the configured changelog source. |
  | `:changelog_path` | `"CHANGELOG.md"` | Compatibility shortcut for the default Markdown-file source path. |
  | `:livebook_base` | `"notebooks"` | Directory searched recursively for `.livemd` notebooks. |
  | `:public_dir` | `"priv/doc_shell/public"` | Where the artifact tree is written. |
  | `:private_dir` | `"priv/doc_shell/private"` | Where the private manifest is written. |
  | `:open_api_adapter` | unset | Adapter module, or unset for an empty OpenAPI document. |
  | `:open_api_options` | `[]` | Extra options merged into the adapter call. |
  | `:openapi_spec_path` | unset | Also write the OpenAPI document unenveloped here, for tools that expect a plain spec file. |
  | `:domains` | `[]` | Ash domains, for the AshOaskit adapter. |
  | `:title` | `"Documentation"` | API title in the OpenAPI `info` block. |
  | `:api_version` | `"0.1.0"` | API version in the OpenAPI `info` block. |
  | `:security_schemes` | `%{}` | Passed to the adapter. The AshOaskit placeholder includes these in `components.securitySchemes`. |
  | `:presentation_source` | `StaticGenerator` | Module producing navigation, search, and content. |
  | `:path_builder` | unset | Function from entry to path; overrides `/docs/{kind}/{id}`. |
  | `:skip_empty` | `true` | Drop entries with no content from the presentation. |
  | `:search_tokens` | `false` | Populate `SearchEntry.tokens`. |
  | `:search_members` | `false` | Include module member names, signatures and docs in page search text. |
  | `:member_metadata` | ExDoc keys, see `DocShell.Generate.ExDoc` | Member metadata keys kept in `modules.json`; `:all` keeps every key. |
  | `:pretty` | `false` | Indent written artifacts for debugging. Artifacts are compact canonical JSON otherwise. |
  | `:write` | `true` | Write the artifact tree. `false` returns the data only. |

  Every key is optional, including `:open_api_adapter` — with no adapter the
  build emits a valid empty OpenAPI 3.1 document rather than failing, so a
  project with no API still gets a complete artifact tree.

  ## One application

  DocShell reads `:doc_shell` and nothing else. It will not look under the host
  application's own key, infer settings from `Mix.Project`, or reach into
  another library's environment. Unknown keys under `:doc_shell` are ignored
  rather than passed along, which keeps a typo from silently reaching an
  adapter.
  """

  @keys [
    :domains,
    :title,
    :api_version,
    :security_schemes,
    :public_dir,
    :private_dir,
    :guide_bases,
    :livebook_base,
    :changelog_source,
    :changelog_options,
    :changelog_path,
    :open_api_adapter,
    :open_api_options,
    :openapi_spec_path,
    :modules,
    :collection,
    :presentation_source,
    :path_builder,
    :skip_empty,
    :search_tokens,
    :search_members,
    :member_metadata,
    :pretty,
    :write
  ]

  @defaults [
    domains: [],
    title: "Documentation",
    api_version: "0.1.0",
    security_schemes: %{},
    public_dir: "priv/doc_shell/public",
    private_dir: "priv/doc_shell/private",
    guide_bases: ["guides"],
    changelog_source: DocShell.Generate.Changelog.Sources.MarkdownFile,
    changelog_options: [],
    changelog_path: "CHANGELOG.md",
    livebook_base: "notebooks",
    open_api_options: [],
    modules: [],
    skip_empty: true,
    search_tokens: false,
    search_members: false,
    member_metadata: DocShell.Generate.ExDoc.default_member_metadata(),
    pretty: false,
    write: true
  ]

  @typedoc "Fully resolved build configuration."
  @type t :: keyword()

  @doc """
  Returns the resolved configuration: defaults, then host config, then
  `overrides`.

  Only recognised keys are read from the application environment.
  """
  @spec load(keyword()) :: t()
  def load(overrides \\ []) do
    configured =
      :doc_shell
      |> Application.get_all_env()
      |> Keyword.take(@keys)

    @defaults
    |> Keyword.merge(configured)
    |> Keyword.merge(overrides)
  end

  @doc """
  Fetches a value that must be present, raising if it is not.

  Reserved for keys with a package default, where absence means the config was
  built by something other than `load/1` rather than that the host forgot
  something.
  """
  @spec fetch!(t(), atom()) :: term()
  def fetch!(config, key), do: Keyword.fetch!(config, key)
  @doc "Resolves and validates build options, returning the offending key on error."
  @spec resolve(term()) :: {:ok, t()} | {:error, term()}
  def resolve(overrides) when is_list(overrides) do
    with true <- Keyword.keyword?(overrides),
         :ok <- known_overrides(overrides),
         config = load(overrides),
         :ok <- validate_values(config) do
      {:ok, config}
    else
      false -> {:error, :config_must_be_a_keyword_list}
      error -> error
    end
  end

  def resolve(_), do: {:error, :config_must_be_a_keyword_list}

  defp known_overrides(overrides) do
    case Keyword.keys(overrides) -- @keys do
      [] -> :ok
      keys -> {:error, {:unknown_options, keys}}
    end
  end

  defp validate_values(config) do
    Enum.reduce_while(config, :ok, fn {key, value}, :ok ->
      case valid_option?(key, value) do
        true -> {:cont, :ok}
        false -> {:halt, {:error, {:invalid_option, key, value}}}
      end
    end)
  end

  defp valid_option?(key, value) when key in [:public_dir, :private_dir],
    do: is_binary(value) and value != ""

  defp valid_option?(_, nil), do: true

  defp valid_option?(key, value) when key in [:modules, :domains],
    do: valid_list?(value, &(is_atom(&1) and &1 not in [nil, true, false]))

  defp valid_option?(:guide_bases, value), do: valid_list?(value, &is_binary/1)
  defp valid_option?(:member_metadata, :all), do: true

  defp valid_option?(:member_metadata, value),
    do: valid_list?(value, &((is_binary(&1) and String.valid?(&1)) or is_atom(&1)))

  defp valid_option?(key, value) when key in [:changelog_options, :open_api_options],
    do: is_list(value) and Keyword.keyword?(value)

  defp valid_option?(key, value)
       when key in [:write, :skip_empty, :search_tokens, :search_members, :pretty],
       do: is_boolean(value)

  defp valid_option?(:path_builder, value), do: is_function(value, 1)

  defp valid_option?(:collection, value),
    do: match?({:ok, _}, DocShell.Generate.Collection.new(value))

  defp valid_option?(:security_schemes, value), do: is_map(value)
  defp valid_option?(:changelog_source, false), do: true

  defp valid_option?(key, value)
       when key in [:changelog_source, :presentation_source, :open_api_adapter],
       do: is_atom(value) and value not in [true, false]

  defp valid_option?(_, value), do: is_binary(value) and String.valid?(value)
  defp valid_list?([], _), do: true

  defp valid_list?([head | tail], predicate),
    do: predicate.(head) and valid_list?(tail, predicate)

  defp valid_list?(_, _), do: false
end

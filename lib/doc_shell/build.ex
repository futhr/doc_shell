defmodule DocShell.Build do
  @moduledoc """
  Extracts documentation, builds a presentation and optionally writes the
  artifacts to disk.

  `run/1` accepts the options in `DocShell.Config`. Explicit options take
  precedence over `config :doc_shell`, followed by package defaults. The default
  module list is empty. The Mix task supplies every module in the current
  application. Both entry points look for `guides/`, `notebooks/` and
  `CHANGELOG.md` unless configured otherwise.

      {:ok, result} =
        DocShell.Build.run(
          modules: [MyApp.Accounts, MyApp.Billing],
          guide_bases: ["guides", "handbook"],
          write: false
        )

  Extraction stops at the first error. Handle `{:error, reason}` before
  publishing a build. For example, invalid guide frontmatter returns an
  error identifying the source file.

  ## In-memory result

  On success, `{:ok, result}` contains `:modules`, `:guides`, `:livebooks`,
  `:changelog`, `:openapi` and `:presentation`. When `:collection` is set, the
  result also includes the normalized descriptor and source provenance.
  Source entries retain their parsed ASTs, including entries omitted from
  navigation. Pass `write: false` to ingest this result directly.

  Use `:changelog_source` and `:changelog_options` to load release notes from
  another source. Set `:presentation_source` to replace the default
  `DocShell.Presentation.StaticGenerator`. The build forwards `:path_builder`,
  `:skip_empty`, `:search_tokens` and `:search_members` to the projector and
  validates the result with `DocShell.Presentation.GraphProjector`.

  ## Written files

  Each output directory has a `manifest.json`. Per-source files identify
  entries and store metadata. Look up a projected entry's body by ID in
  `content.json` and module member documentation in `modules.json`.
  Projector backlinks stay in memory.

  Files use compact canonical JSON by default. Collection digests cover the
  actual bytes written. Use `pretty: true` for indented output. See the
  [artifact contract notebook](artifact-contract.html) for the directory layout.
  """

  alias DocShell.Config
  alias DocShell.Generate.Changelog
  alias DocShell.Generate.Collection
  alias DocShell.Generate.ExDoc
  alias DocShell.Generate.Guides
  alias DocShell.Generate.Livebooks
  alias DocShell.Generate.OpenApi
  alias DocShell.Presentation.GraphProjector
  alias DocShell.Presentation.Source
  alias DocShell.Presentation.StaticGenerator

  @doc """
  Returns the extracted sources and presentation, or the first build error.

  Pass `write: false` to skip file output. See `DocShell.Config` for the
  supported overrides.
  """
  @spec run(keyword()) :: {:ok, map()} | {:error, term()}
  def run(overrides \\ []) do
    with {:ok, config} <- Config.resolve(overrides),
         :ok <- validate_destinations(config),
         {:ok, extracted} <- extract(config),
         {:ok, extracted, collection} <- prepare_collection(extracted, config),
         {:ok, presentation} <- project(extracted, config),
         result = extracted |> Map.put(:presentation, presentation) |> put_collection(collection),
         :ok <- maybe_write(config, result) do
      {:ok, result}
    end
  end

  defp extract(config) do
    with {:ok, modules} <-
           ExDoc.extract(config[:modules] || [], member_metadata: config[:member_metadata]),
         {:ok, guides} <- Guides.extract(config[:guide_bases] || []),
         {:ok, livebooks} <- Livebooks.extract(config[:livebook_base] || "notebooks"),
         {:ok, changelog} <- Changelog.extract(config),
         {:ok, openapi} <- openapi(config) do
      {:ok,
       %{
         modules: modules,
         guides: guides,
         livebooks: livebooks,
         changelog: changelog,
         openapi: openapi
       }}
    end
  end

  defp project(extracted, config) do
    entries =
      extracted.modules ++ extracted.guides ++ extracted.livebooks ++ extracted.changelog

    source = config[:presentation_source] || StaticGenerator

    opts =
      [entries: entries]
      |> put_option(config, :path_builder)
      |> put_option(config, :skip_empty)
      |> put_option(config, :search_tokens)
      |> put_option(config, :search_members)

    with :ok <- validate_projector_input(source, entries),
         {:ok, presentation} <- GraphProjector.project(source, opts),
         :ok <- validate_collection_projection(config[:collection], entries, presentation) do
      {:ok, presentation}
    end
  end

  # StaticGenerator checks IDs before filtering, including when called directly.
  defp validate_projector_input(StaticGenerator, _), do: :ok
  defp validate_projector_input(_, entries), do: Source.validate_ids(entries)

  defp validate_collection_projection(nil, _, _), do: :ok

  defp validate_collection_projection(_, entries, presentation),
    do: DocShell.Generate.Collection.Provenance.validate_projection(entries, presentation.content)

  defp put_option(opts, config, key) do
    case Keyword.fetch(config, key) do
      {:ok, nil} -> opts
      {:ok, value} -> Keyword.put(opts, key, value)
      :error -> opts
    end
  end

  defp openapi(config), do: openapi(config[:open_api_adapter], config)

  defp openapi(nil, config) do
    {:ok,
     %{
       "openapi" => "3.1.0",
       "info" => %{
         "title" => config[:title] || "Documentation",
         "version" => config[:api_version] || "0.1.0"
       },
       "paths" => %{}
     }}
  end

  defp openapi(adapter, config) do
    defaults = [
      domains: config[:domains] || [],
      title: config[:title],
      api_version: config[:api_version],
      security_schemes: config[:security_schemes] || %{}
    ]

    OpenApi.extract(adapter, Keyword.merge(defaults, config[:open_api_options] || []))
  end

  defp maybe_write(config, result) do
    case Keyword.get(config, :write, true) do
      false -> :ok
      _ -> DocShell.Build.Tree.write(config, result)
    end
  end

  defp prepare_collection(extracted, config) do
    case config[:collection] do
      nil ->
        {:ok, extracted, nil}

      value ->
        with {:ok, descriptor} <- Collection.new(value),
             {:ok, normalized, sources} <- Collection.prepare(descriptor, extracted) do
          {:ok, normalized, %{descriptor: descriptor, sources: sources}}
        end
    end
  end

  defp put_collection(result, nil), do: result
  defp put_collection(result, collection), do: Map.put(result, :collection, collection)

  defp validate_destinations(config) do
    public = Path.expand(config[:public_dir])
    private = Path.expand(config[:private_dir])
    raw = config[:openapi_spec_path]

    cond do
      inside?(public, private) or inside?(private, public) ->
        {:error, {:conflicting_output_directories, public, private}}

      raw && (inside?(Path.expand(raw), public) or inside?(Path.expand(raw), private)) ->
        {:error, {:conflicting_openapi_path, raw}}

      true ->
        :ok
    end
  end

  defp inside?(path, directory),
    do: path == directory or String.starts_with?(path, directory <> "/")
end

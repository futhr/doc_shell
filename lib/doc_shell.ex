defmodule DocShell do
  @moduledoc """
  Builds versioned JSON from Elixir documentation and projects collections of
  those files into sites.

  ## Build documentation

  Run `mix doc_shell.build` to document every module in the current application.
  The task starts the application by default. Pass `--no-start` to compile and
  load its specification without starting the supervision tree.

  Use `DocShell.Build.run/1` to select modules or work with the result in
  memory. For example, this build reads the docs for `DocShell.Ast` along
  with any configured guides, notebooks and release notes.

      iex> {:ok, result} = DocShell.Build.run(modules: [DocShell.Ast], write: false)
      ...> Enum.map(result.modules, & &1["id"])
      ["DocShell.Ast"]

  You can also use the extractors independently.

    * `DocShell.Generate.ExDoc` reads the docs chunk of compiled modules.
    * `DocShell.Generate.Guides` reads Markdown and optional YAML frontmatter.
    * `DocShell.Generate.Livebooks` indexes `.livemd` notebooks.
    * `DocShell.Generate.Changelog` loads release notes from `CHANGELOG.md`
      or a custom source.
    * `DocShell.Generate.OpenApi` loads an API description from Ash domains,
      an OpenApiSpex module, raw JSON or a custom adapter.

  ## Read the artifacts

  The default `DocShell.Presentation.StaticGenerator` builds navigation,
  search entries and a map of document IDs to `DocShell.Ast` nodes. Use
  `DocShell.Presentation.GraphProjector` to supply a different organization.

  `DocShell.Artifact` wraps each payload in a versioned envelope. Read the
  current version with `schema_version/0`. A `doc-shell/v2` reader rejects v1
  files because the layout of module members changed. In v2, navigation
  carries references with `id`, `title`, `anchor` and `kind`. Read member docs,
  `doc_state` and metadata from `modules.json`. See the
  [artifact contract notebook](artifact-contract.html) for the full layout.

  ## Publish or serve documentation

  For a site spanning multiple packages or releases, load each collection
  with `DocShell.Generate.Collection.load/1`. Supply routes and navigation to
  `DocShell.Presentation.SiteProjector` through a `DocShell.Presentation.SiteSource`.
  Use the projected site in your application or pass it to
  `DocShell.Presentation.StaticExporter` with a renderer.

  `DocShell.Web.Cache` can hold validated artifacts in ETS without Plug.
  With Plug installed, `DocShell.Web.Plug` serves the files over HTTP after
  your application's authorization gate allows the request.
  """

  @schema_version "doc-shell/v2"

  @doc """
  Returns the schema version used in DocShell artifact envelopes.

      iex> DocShell.schema_version()
      "doc-shell/v2"
  """
  @spec schema_version() :: String.t()
  def schema_version, do: @schema_version
end

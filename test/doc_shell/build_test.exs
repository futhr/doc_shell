defmodule DocShell.BuildTest do
  @moduledoc false

  use ExUnit.Case, async: true

  import DocShell.TmpDir

  alias DocShell.Artifact
  alias DocShell.Build
  alias DocShell.Generate.OpenApi.Adapters.RawJson
  alias DocShell.Json.Canonical

  test "invalid UTF-8 files return source-tagged errors" do
    root = tmp_dir!()
    guide = Path.join(root, "invalid.md")
    book = Path.join(root, "invalid.livemd")
    File.write!(guide, <<255>>)
    File.write!(book, <<255>>)
    opts = [write: false, modules: [], changelog_source: nil]

    assert {:error, {^guide, :invalid_utf8}} =
             Build.run(opts ++ [guide_bases: [root], livebook_base: "missing"])

    assert {:error, {^book, :invalid_utf8}} =
             Build.run(opts ++ [guide_bases: [], livebook_base: root])
  end

  test "invalid OpenAPI JSON returns the same boundary error with or without collection mode" do
    root = tmp_dir!()

    collection = %{
      id: "api",
      title: "API",
      version: "1",
      revision: "a",
      tree_digest: "sha256:" <> String.duplicate("b", 64),
      artifact_dir: root,
      source_url: "https://example.invalid",
      edit_base_url: "https://example.invalid/edit"
    }

    for spec <- [
          %{"openapi" => "3.1.0", "bad" => self()},
          %{:openapi => "3.1.0", "openapi" => "3.1.0"}
        ],
        mode <- [nil, collection] do
      assert {:error, {:invalid_openapi_json, _}} =
               Build.run(
                 write: false,
                 modules: [],
                 guide_bases: [],
                 livebook_base: "missing",
                 changelog_source: nil,
                 collection: mode,
                 open_api_adapter: RawJson,
                 open_api_options: [spec: spec]
               )
    end
  end

  test "default configuration builds without host application settings" do
    root = tmp_dir!()

    assert {:ok, result} =
             Build.run(
               modules: [],
               guide_bases: [],
               livebook_base: Path.join(root, "missing"),
               public_dir: Path.join(root, "public"),
               private_dir: Path.join(root, "private")
             )

    assert result.openapi["openapi"] == "3.1.0"
    assert result.openapi["paths"] == %{}
  end

  test "build emits the complete public and private artifact tree" do
    root = tmp_dir!()
    public = Path.join(root, "public")
    private = Path.join(root, "private")
    spec = %{"openapi" => "3.1.0", "info" => %{"title" => "Test"}, "paths" => %{}}

    assert {:ok, result} =
             Build.run(
               modules: [DocShell],
               guide_bases: [],
               livebook_base: Path.join(root, "missing"),
               public_dir: public,
               private_dir: private,
               open_api_adapter: RawJson,
               open_api_options: [spec: spec]
             )

    assert result.openapi == spec

    assert Enum.sort(File.ls!(public)) ==
             Enum.sort(
               ~w(changelog.json content.json guides.json livebooks.json manifest.json modules.json navigation.json openapi.json search-index.json)
             )

    assert File.ls!(private) == ["manifest.json"]

    assert {:ok, [%{"id" => "DocShell"}]} =
             Artifact.read(Path.join(public, "modules.json"))

    assert {:ok, content} = Artifact.read(Path.join(public, "content.json"))
    assert is_map(content)

    generation_ids =
      [public, private]
      |> Enum.flat_map(&Path.wildcard(Path.join(&1, "*.json")))
      |> Enum.map(fn path ->
        {:ok, envelope} = Artifact.read_envelope(path)
        envelope["generation_id"]
      end)

    assert [_] = Enum.uniq(generation_ids)
  end

  test "build returns an error tuple (not a crash) when the output tree is unwritable" do
    root = tmp_dir!()
    # A regular file where a directory is expected makes mkdir_p fail.
    blocker = Path.join(root, "blocker")
    File.write!(blocker, "i am a file")

    assert {:error, _} =
             Build.run(
               modules: [],
               guide_bases: [],
               livebook_base: Path.join(root, "missing"),
               public_dir: Path.join(blocker, "public"),
               private_dir: Path.join(root, "private")
             )
  end

  defmodule FixedProjector do
    @moduledoc false

    @behaviour DocShell.Presentation.Source

    @impl DocShell.Presentation.Source
    def project(_) do
      {:ok,
       %{
         schema_version: DocShell.schema_version(),
         navigation: [
           %DocShell.Presentation.NavigationItem{id: "g", title: "Graph", path: "/g"}
         ],
         search: [
           %DocShell.Presentation.SearchEntry{id: "g", title: "Graph", content: "", path: "/g"}
         ],
         content: %{"g" => []}
       }}
    end
  end

  defmodule GraphChangelogSource do
    @moduledoc false

    @behaviour DocShell.Generate.Changelog.Source

    alias DocShell.Generate.Changelog

    @impl true
    def load(opts) do
      opts
      |> Keyword.fetch!(:markdown)
      |> Changelog.from_markdown("graph://docs/releases")
    end
  end

  test "each manifest describes the directory it sits in" do
    {public, private, _} = dirs("manifest")

    {:ok, _} = Build.run(base_opts(public, private))

    {:ok, public_manifest} = Artifact.read(Path.join(public, "manifest.json"))
    {:ok, private_manifest} = Artifact.read(Path.join(private, "manifest.json"))

    assert "navigation.json" in public_manifest["artifacts"]

    for name <- public_manifest["artifacts"] do
      assert File.exists?(Path.join(public, name)), "#{name} listed but not written"
    end

    assert private_manifest["artifacts"] == []
  end

  test "per-source artifacts carry no AST, and content.json holds it once" do
    {public, private, _} = dirs("dedupe")

    {:ok, result} = Build.run(base_opts(public, private))

    {:ok, [module_entry | _]} = Artifact.read(Path.join(public, "modules.json"))
    {:ok, content} = Artifact.read(Path.join(public, "content.json"))

    refute Map.has_key?(module_entry, "ast")
    assert module_entry["id"] == "DocShell.Ast"
    assert content[module_entry["id"]] != []

    assert [%{"ast" => ast}] = result.modules
    assert ast != []
  end

  test "write: false returns the data without touching the filesystem" do
    {public, private, _} = dirs("nowrite")

    {:ok, result} = Build.run([write: false] ++ base_opts(public, private))

    assert result.modules != []
    refute File.exists?(public)
    refute File.exists?(private)
  end

  test "presentation_source selects a host projector and validates its output" do
    {public, private, _} = dirs("projector")

    opts = [presentation_source: FixedProjector] ++ base_opts(public, private)
    {:ok, result} = Build.run(opts)

    assert Enum.map(result.presentation.navigation, & &1.id) == ["g"]
  end

  test "changelog_source selects a host release-note source" do
    {public, private, _} = dirs("changelog-source")

    opts =
      [
        changelog_source: GraphChangelogSource,
        changelog_options: [markdown: "## v1.0.0 (2026-08-28)\n\n* release: from graph"]
      ] ++ base_opts(public, private)

    {:ok, result} = Build.run(opts)

    assert [%{"id" => "changelog-v1.0.0", "meta" => %{"source_path" => "graph://docs/releases"}}] =
             result.changelog

    assert {:ok, [%{"id" => "changelog-v1.0.0"}]} =
             Artifact.read(Path.join(public, "changelog.json"))
  end

  test "both the default and custom projectors reject duplicate IDs before filtering" do
    root = tmp_dir!()
    first = Path.join(root, "first.md")
    second = Path.join(root, "second.md")
    File.write!(first, "---\nid: intro\n---\n")
    File.write!(second, "---\nid: intro\n---\n# Introduction")

    for source <- [nil, FixedProjector] do
      assert {:error, {:duplicate_document_id, "intro", [^first, ^second]}} =
               Build.run(
                 write: false,
                 modules: [],
                 guide_bases: [root],
                 livebook_base: "missing",
                 changelog_source: nil,
                 presentation_source: source,
                 path_builder: fn _ -> flunk("built a path for a duplicate ID") end
               )
    end
  end

  test "an invalid host projector fails the build rather than writing bad artifacts" do
    {public, private, _} = dirs("bad-projector")

    opts = [presentation_source: __MODULE__] ++ base_opts(public, private)

    assert {:error, :graph_projector_unavailable} = Build.run(opts)
    refute File.exists?(public)
  end

  test "an explicitly nil option falls back to the producer's own default" do
    {public, private, _} = dirs("nil-option")

    opts = [path_builder: nil, presentation_source: nil] ++ base_opts(public, private)
    {:ok, result} = Build.run(opts)

    assert Enum.any?(result.presentation.navigation, &(&1.path == "/docs/module/DocShell.Ast"))
    assert Enum.all?(result.presentation.navigation, &String.starts_with?(&1.path, "/docs/"))
  end

  test "path_builder reaches the presentation producer" do
    {public, private, _} = dirs("paths")

    opts =
      [path_builder: fn entry -> "/handbook/" <> entry["id"] end] ++ base_opts(public, private)

    {:ok, result} = Build.run(opts)

    for index <- [result.presentation.navigation, result.presentation.search] do
      assert Enum.any?(index, &(&1.path == "/handbook/DocShell.Ast"))
      assert Enum.all?(index, &(&1.path == "/handbook/" <> &1.id))
    end
  end

  test "search_tokens is off by default and can be turned on" do
    {public, private, _} = dirs("tokens")

    {:ok, without} = Build.run(base_opts(public, private))
    {:ok, with_tokens} = Build.run([search_tokens: true] ++ base_opts(public, private))

    assert Enum.all?(without.presentation.search, &(&1.tokens == []))
    assert Enum.any?(with_tokens.presentation.search, &(&1.tokens != []))
  end

  test "openapi_spec_path writes an unenveloped document for external tooling" do
    {public, private, root} = dirs("sidecar")
    spec_path = Path.join(root, "openapi.json")

    opts = [openapi_spec_path: spec_path] ++ base_opts(public, private)
    {:ok, _} = Build.run(opts)

    spec = spec_path |> File.read!() |> Jason.decode!()

    assert spec["openapi"] == "3.1.0"
    refute Map.has_key?(spec, "schema_version")

    assert {:ok, %{"openapi" => "3.1.0"}} = Artifact.read(Path.join(public, "openapi.json"))
  end

  defp dirs(prefix) do
    root = tmp_dir!(prefix)
    {Path.join(root, "public"), Path.join(root, "private"), root}
  end

  defp base_opts(public, private) do
    [
      modules: [DocShell.Ast],
      guide_bases: [],
      livebook_base: "does-not-exist",
      public_dir: public,
      private_dir: private
    ]
  end

  test "default OpenAPI includes the configured API version and passes schema validation" do
    assert {:ok, result} =
             Build.run(
               write: false,
               modules: [],
               guide_bases: [],
               livebook_base: "missing",
               changelog_source: nil,
               api_version: "2.3.4"
             )

    assert result.openapi["info"]["version"] == "2.3.4"
    assert Oaskit.SpecValidator.validate!(result.openapi)
  end

  test "invalid configuration fails before extraction" do
    for opts <- [
          %{},
          [:bad],
          [guide_bases: "guides"],
          [modules: [nil]],
          [open_api_options: [:bad]],
          [path_builder: :bad],
          [write: "false"],
          [public_dir: nil],
          [private_dir: ""],
          [domains: :bad],
          [security_schemes: []],
          [open_api_adapter: false],
          [title: 1]
        ] do
      assert {:error, _} = Build.run(opts)
    end

    assert {:error, {:unknown_options, [:guid_bases]}} = Build.run(guid_bases: [])
  end

  test "conflicting output destinations fail before writing" do
    root = tmp_dir!()
    public = Path.join(root, "public")

    for private <- [public, public <> "/.", Path.join(public, "nested"), root] do
      assert {:error, {:conflicting_output_directories, _, _}} =
               Build.run(public_dir: public, private_dir: private)
    end

    for raw <- [public, Path.join(public, "openapi.json"), Path.join(root, "private/raw.json")] do
      assert {:error, {:conflicting_openapi_path, ^raw}} =
               Build.run(
                 public_dir: public,
                 private_dir: Path.join(root, "private"),
                 openapi_spec_path: raw
               )
    end

    refute File.exists?(public)
  end

  test "late encoding and sidecar failures preserve all existing output bytes" do
    {public, private, root} = dirs("transaction")
    opts = base_opts(public, private)
    assert {:ok, _} = Build.run(opts)
    before = Map.new(Path.wildcard(Path.join(root, "**/*.json")), &{&1, File.read!(&1)})

    bad = [
      open_api_adapter: RawJson,
      open_api_options: [spec: %{"openapi" => "3.1.0", "bad" => self()}]
    ]

    assert {:error, _} = Build.run(Keyword.merge(opts, bad))
    assert {:error, _} = Build.run(Keyword.put(opts, :openapi_spec_path, root))
    for {path, bytes} <- before, do: assert(File.read!(path) == bytes)

    refute Enum.any?(
             Path.wildcard(Path.join(root, "**/*"), match_dot: true),
             &String.ends_with?(&1, [".stage", ".backup", ".lock"])
           )
  end

  describe "artifact size and shape" do
    @member_doc "Creates the destination directory if needed"

    test "member documentation is written once, in modules.json" do
      {public, private, _} = dirs("member-docs")
      assert {:ok, _} = Build.run(Keyword.put(base_opts(public, private), :modules, [Artifact]))

      bytes =
        Map.new(Path.wildcard(Path.join(public, "*.json")), &{Path.basename(&1), File.read!(&1)})

      counts =
        Map.new(bytes, fn {name, json} -> {name, length(String.split(json, @member_doc)) - 1} end)

      assert counts["modules.json"] == 1
      assert counts |> Map.delete("modules.json") |> Map.values() |> Enum.all?(&(&1 == 0))

      {:ok, navigation} = Artifact.read(Path.join(public, "navigation.json"))
      item = Enum.find(navigation, &(&1["id"] == "DocShell.Artifact"))
      refs = Map.new(item["meta"]["members"], &{&1["id"], &1})

      assert refs["function:write/3"] == %{
               "id" => "function:write/3",
               "title" => "write/3",
               "anchor" => "write/3",
               "kind" => "function"
             }

      assert Enum.all?(
               Map.values(refs),
               &(Enum.sort(Map.keys(&1)) == ~w(anchor id kind title))
             )
    end

    test "artifacts are compact canonical JSON unless pretty output is requested" do
      {public, private, root} = dirs("compact")
      assert {:ok, _} = Build.run(base_opts(public, private))
      paths = Path.wildcard(Path.join([root, "*", "*.json"]))
      assert length(paths) == 10

      for path <- paths do
        bytes = File.read!(path)
        assert {:ok, envelope} = Artifact.read_envelope(path)
        assert {:ok, canonical} = Canonical.encode(envelope)
        assert bytes == canonical <> "\n"
      end

      {pretty_public, pretty_private, _} = dirs("pretty")
      assert {:ok, _} = Build.run(base_opts(pretty_public, pretty_private) ++ [pretty: true])
      pretty = File.read!(Path.join(pretty_public, "modules.json"))
      compact = File.read!(Path.join(public, "modules.json"))

      assert pretty =~ "\n  \"data\": ["
      assert byte_size(pretty) > byte_size(compact)
      assert {:ok, data} = Artifact.read(Path.join(public, "modules.json"))
      assert {:ok, ^data} = Artifact.read(Path.join(pretty_public, "modules.json"))
    end

    test "collection digests cover the canonical data that was written" do
      for pretty <- [false, true] do
        {public, private, _} = dirs("digests")
        descriptor = collection_descriptor(public)

        opts =
          base_opts(public, private) ++ [collection: descriptor, pretty: pretty]

        assert {:ok, _} = Build.run(opts)
        assert {:ok, loaded} = DocShell.Generate.Collection.load(descriptor)
        {:ok, collection} = Artifact.read(Path.join(public, "collection.json"))

        for {name, digest} <- collection["artifacts"] do
          assert {:ok, ^digest} = Canonical.digest(loaded.artifacts[name])
        end
      end
    end
  end

  test "an artifact that cannot be encoded is reported with its path before staging" do
    {public, private, root} = dirs("tree-error")

    result = %{
      modules: [%{"id" => "M", "pid" => self()}],
      guides: [],
      livebooks: [],
      changelog: [],
      openapi: %{},
      presentation: %{navigation: [], search: [], content: %{}}
    }

    path = Path.join(public, "modules.json")

    assert {:error, {^path, _}} =
             DocShell.Build.Tree.write([public_dir: public, private_dir: private], result)

    assert File.ls!(root) == []
  end

  defp collection_descriptor(artifact_dir) do
    %{
      id: "build_fixture",
      title: "Build fixture",
      version: "1.0.0",
      revision: String.duplicate("a", 40),
      tree_digest: "sha256:" <> String.duplicate("b", 64),
      artifact_dir: artifact_dir,
      source_url: "https://example.invalid/build_fixture",
      edit_base_url: "https://example.invalid/build_fixture/edit/revision"
    }
  end
end

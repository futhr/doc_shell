defmodule DocShell.Presentation.GraphProjectorTest do
  @moduledoc false

  use ExUnit.Case, async: true

  alias DocShell.Presentation.Backlink
  alias DocShell.Presentation.GraphProjector
  alias DocShell.Presentation.NavigationItem
  alias DocShell.Presentation.SearchEntry
  alias DocShell.Presentation.StaticGenerator

  defmodule Projector do
    @behaviour DocShell.Presentation.GraphProjector

    @impl DocShell.Presentation.GraphProjector
    def project(opts), do: {:ok, Keyword.fetch!(opts, :presentation)}
  end

  defmodule InvalidProjector do
    @behaviour DocShell.Presentation.GraphProjector

    @impl DocShell.Presentation.GraphProjector
    def project(_), do: :invalid
  end

  defmodule FailingProjector do
    @behaviour DocShell.Presentation.GraphProjector

    @impl DocShell.Presentation.GraphProjector
    def project(_), do: {:error, :unavailable}
  end

  defmodule RaisingProjector do
    @behaviour DocShell.Presentation.GraphProjector

    @impl DocShell.Presentation.GraphProjector
    def project(_), do: raise("projector exploded")
  end

  defmodule LegacyProjector do
    @moduledoc false
    @behaviour DocShell.Presentation.GraphProjector

    # The string-keyed maps every projector returned before the contract
    # became structs.
    @impl DocShell.Presentation.GraphProjector
    def project(_) do
      {:ok,
       %{
         schema_version: "doc-shell/v2",
         navigation: [%{"id" => "a", "title" => "A", "path" => "/a", "children" => []}],
         search: [],
         content: %{}
       }}
    end
  end

  defmodule VersionProjector do
    @moduledoc false
    @behaviour DocShell.Presentation.GraphProjector

    @impl DocShell.Presentation.GraphProjector
    def project(_),
      do: {:ok, %{schema_version: "doc-shell/v1", navigation: [], search: [], content: %{}}}
  end

  test "a graph source and the built-in generator share one presentation shape" do
    entry = %{
      "id" => "intro",
      "title" => "Intro",
      "kind" => "guide",
      "ast" => [%{"tag" => "p", "attrs" => %{}, "content" => ["Hello"], "meta" => %{}}],
      "meta" => %{}
    }

    assert {:ok, static} = StaticGenerator.project(entries: [entry])
    assert {:ok, graph} = GraphProjector.project(Projector, presentation: static)
    assert graph == static
  end

  describe "project/2 guards a host module" do
    test "reports an unavailable projector that does not export project/1" do
      assert {:error, :graph_projector_unavailable} = GraphProjector.project(Enum, [])
    end

    test "rejects a projector result outside the callback contract" do
      assert {:error, :invalid_graph_projector_result} =
               GraphProjector.project(InvalidProjector, [])
    end

    test "preserves a projector error tuple" do
      assert {:error, :unavailable} = GraphProjector.project(FailingProjector, [])
    end

    test "normalizes a projector exception into an error tuple" do
      assert {:error, {:graph_projector_failed, "projector exploded"}} =
               GraphProjector.project(RaisingProjector, [])
    end
  end

  describe "validate/1" do
    test "accepts a fully-formed presentation, backlinks included" do
      presentation = %{
        schema_version: "doc-shell/v2",
        navigation: [%NavigationItem{id: "a", title: "A", path: "/a"}],
        search: [%SearchEntry{id: "a", title: "A", content: "body", path: "/a"}],
        content: %{"a" => []},
        backlinks: %{"a" => [%Backlink{id: "b", title: "B", path: "/b"}]}
      }

      assert {:ok, ^presentation} = GraphProjector.validate(presentation)
    end

    test "rejects the pre-struct shape, naming the field that is wrong" do
      assert {:error, {:invalid_presentation, {:navigation, :expected, NavigationItem}}} =
               GraphProjector.project(LegacyProjector, [])
    end

    test "rejects a presentation built for another schema version" do
      assert {:error, {:invalid_presentation, {:unsupported_schema_version, "doc-shell/v1"}}} =
               GraphProjector.project(VersionProjector, [])
    end

    test "rejects a presentation with no schema version at all" do
      assert {:error, {:invalid_presentation, :missing_schema_version}} =
               GraphProjector.validate(%{navigation: []})
    end

    test "rejects typed entries whose fields violate the contract" do
      presentation = %{
        schema_version: "doc-shell/v2",
        navigation: [%NavigationItem{id: nil, title: "A", path: "/a"}],
        search: [],
        content: %{}
      }

      assert {:error, {:invalid_presentation, {:navigation, :expected, NavigationItem}}} =
               GraphProjector.validate(presentation)
    end

    test "rejects invalid search tokens" do
      presentation = %{
        schema_version: "doc-shell/v2",
        navigation: [],
        search: [%SearchEntry{id: "a", title: "A", content: "", path: "/a", tokens: :all}],
        content: %{}
      }

      assert {:error, {:invalid_presentation, {:search, :expected, SearchEntry}}} =
               GraphProjector.validate(presentation)
    end

    test "rejects backlinks that are not Backlink structs" do
      presentation = %{
        schema_version: "doc-shell/v2",
        navigation: [],
        search: [],
        content: %{},
        backlinks: %{"a" => [%{"id" => "b"}]}
      }

      assert {:error, {:invalid_presentation, {:backlinks, :expected, Backlink}}} =
               GraphProjector.validate(presentation)
    end

    test "rejects backlinks whose fields violate the contract" do
      presentation = %{
        schema_version: "doc-shell/v2",
        navigation: [],
        search: [],
        content: %{},
        backlinks: %{"a" => [%Backlink{id: "b", title: nil, path: "/b"}]}
      }

      assert {:error, {:invalid_presentation, {:backlinks, :expected, Backlink}}} =
               GraphProjector.validate(presentation)
    end

    test "rejects backlinks that are not a map" do
      presentation = %{
        schema_version: "doc-shell/v2",
        navigation: [],
        search: [],
        content: %{},
        backlinks: []
      }

      assert {:error, {:invalid_presentation, {:backlinks, :expected_a_map}}} =
               GraphProjector.validate(presentation)
    end

    test "rejects content that is not a map of id to nodes" do
      base = %{schema_version: "doc-shell/v2", navigation: [], search: []}

      assert {:error, {:invalid_presentation, {:content, :expected_a_map}}} =
               GraphProjector.validate(Map.put(base, :content, []))

      assert {:error, {:invalid_presentation, {:content, :expected_id_to_nodes}}} =
               GraphProjector.validate(Map.put(base, :content, %{"a" => "not-a-list"}))
    end

    test "rejects a search list that is not a list" do
      assert {:error, {:invalid_presentation, {:search, :expected_a_list}}} =
               GraphProjector.validate(%{
                 schema_version: "doc-shell/v2",
                 navigation: [],
                 search: :nope,
                 content: %{}
               })
    end
  end

  test "rejects invalid recursive AST and non-JSON metadata" do
    base = %{schema_version: DocShell.schema_version(), navigation: [], search: [], content: %{}}

    for nodes <- [
          [42],
          [%{"wat" => true}],
          [self()],
          [<<255>>],
          ["text" | :bad],
          [%{"tag" => "p", "attrs" => %{}, "content" => [], "meta" => %{atom: 1}}],
          [%{"tag" => "p", "attrs" => %{}, "content" => [], "meta" => %{}, "future" => self()}]
        ] do
      assert {:error, _} = GraphProjector.validate(%{base | content: %{"id" => nodes}})
    end

    for meta <- [%{atom: 1}, %{"pid" => self()}] do
      nav = %NavigationItem{id: "a", title: "A", path: "/", meta: meta}
      assert {:error, _} = GraphProjector.validate(%{base | navigation: [nav]})
    end

    assert {:ok, _} = GraphProjector.validate(%{base | content: %{"a" => ["valid"]}})
  end

  test "checks semantic identity, references and shared paths" do
    nav = %NavigationItem{id: "a", title: "A", path: "/a"}
    search = %SearchEntry{id: "a", title: "A", path: "/a", content: ""}

    base = %{
      schema_version: DocShell.schema_version(),
      navigation: [nav],
      search: [search],
      content: %{"a" => []}
    }

    for {presentation, reason} <- [
          {%{base | navigation: [nav, nav]}, {:duplicate_id, :navigation, "a"}},
          {%{base | navigation: [%{nav | children: [nav]}]}, {:duplicate_id, :navigation, "a"}},
          {%{base | search: [search, search]}, {:duplicate_id, :search, "a"}},
          {%{base | content: %{}}, {:missing_content, :navigation, "a"}},
          {%{base | navigation: [], content: %{}}, {:missing_content, :search, "a"}},
          {%{base | search: [%{search | path: "/different"}]},
           {:path_mismatch, "a", "/a", "/different"}}
        ] do
      assert {:error, {:invalid_presentation, ^reason}} = GraphProjector.validate(presentation)
    end

    for presentation <- [
          %{base | navigation: [%{nav | id: ""}]},
          %{base | navigation: [%{nav | children: [nav | :tail]}]},
          %{base | search: [search | :tail]},
          %{base | search: [%{search | tokens: ["a" | :tail]}]},
          %{base | content: %{"" => []}}
        ] do
      assert {:error, {:invalid_presentation, _}} = GraphProjector.validate(presentation)
    end

    group = %NavigationItem{id: "group", title: "Group", path: "", children: [nav]}

    external = %NavigationItem{
      id: "external",
      title: "External",
      path: "https://example.invalid/docs"
    }

    assert {:ok, _} = GraphProjector.validate(%{base | navigation: [group, external]})

    assert {:ok, _} =
             GraphProjector.validate(%{
               base
               | navigation: [],
                 search: [%{search | id: "external", path: external.path}]
             })
  end

  test "backlink targets are local but their origins may belong to a larger host graph" do
    origin = %Backlink{id: "outside", title: "Outside", path: "/host-page"}

    base = %{
      schema_version: DocShell.schema_version(),
      navigation: [],
      search: [],
      content: %{"a" => []},
      backlinks: %{"a" => [origin]}
    }

    assert {:ok, _} = GraphProjector.validate(base)

    assert {:error, {:invalid_presentation, {:missing_content, :backlinks, "a"}}} =
             GraphProjector.validate(%{base | content: %{}})

    assert {:error, {:invalid_presentation, {:duplicate_id, :backlinks, "outside"}}} =
             GraphProjector.validate(%{base | backlinks: %{"a" => [origin, origin]}})

    nav = %NavigationItem{id: "a", title: "A", path: "/a"}

    assert {:error, {:invalid_presentation, {:path_mismatch, "a", "/a", "/host-page"}}} =
             GraphProjector.validate(%{
               base
               | navigation: [nav],
                 backlinks: %{"a" => [%{origin | id: "a"}]}
             })
  end

  test "backlink origins agree with paths known only through search" do
    origin = %Backlink{id: "a", title: "A", path: "/a"}
    search = %SearchEntry{id: "a", title: "A", path: "/a", content: "Body"}

    base = %{
      schema_version: DocShell.schema_version(),
      navigation: [],
      search: [search],
      content: %{"a" => [], "target" => []},
      backlinks: %{}
    }

    assert {:ok, ^base} = GraphProjector.validate(base)
    assert {:ok, _} = GraphProjector.validate(%{base | backlinks: %{"target" => [origin]}})

    assert {:error, {:invalid_presentation, {:path_mismatch, "a", "/a", "/other"}}} =
             GraphProjector.validate(%{
               base
               | backlinks: %{"target" => [%{origin | path: "/other"}]}
             })
  end
end

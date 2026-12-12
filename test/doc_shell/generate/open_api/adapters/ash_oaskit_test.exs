defmodule DocShell.Generate.OpenApi.Adapters.AshOaskitTest do
  @moduledoc false

  # async: false — one test unloads the optional AshOaskit dependency to verify
  # the adapter's behavior in hosts that do not install it.
  use ExUnit.Case, async: false

  alias DocShell.Build
  alias DocShell.Generate.OpenApi
  alias DocShell.Generate.OpenApi.Adapters.AshOaskit
  alias DocShell.OpenApiFixtures.Domain

  test "returns a valid empty spec when no domains are configured" do
    assert {:ok, spec} = AshOaskit.load(domains: [], title: "My API", api_version: "2.0.0")

    assert spec["openapi"] == "3.1.0"
    assert spec["info"] == %{"title" => "My API", "version" => "2.0.0"}
    assert spec["paths"] == %{}
    assert spec["components"] == %{"securitySchemes" => %{}}
  end

  test "an empty domain list preserves configured schemes and the placeholder version" do
    schemes = %{"bearer" => %{"type" => "http", "scheme" => "bearer"}}

    assert {:ok, spec} =
             OpenApi.extract(AshOaskit, domains: [], version: "3.0", security_schemes: schemes)

    assert spec == %{
             "openapi" => "3.1.0",
             "info" => %{"title" => "Documentation", "version" => "0.1.0"},
             "paths" => %{},
             "components" => %{"securitySchemes" => schemes}
           }
  end

  test "a bogus domain surfaces as an error tuple, not a crash" do
    assert {:error, {:ash_oaskit_spec_failed, message}} =
             AshOaskit.load(domains: [__MODULE__.NotADomain], title: "T")

    assert message =~ "NotADomain"
  end

  test "reports when the optional dependency is not installed" do
    ebin = Application.app_dir(:ash_oaskit, "ebin")
    ebin_charlist = String.to_charlist(ebin)
    dependency = Elixir.AshOaskit
    {:module, ^dependency} = Code.ensure_loaded(dependency)

    on_exit(fn ->
      true = :code.add_patha(ebin_charlist)
      {:module, ^dependency} = Code.ensure_loaded(dependency)
    end)

    true = :code.del_path(ebin_charlist)
    true = :code.delete(dependency)
    :code.purge(dependency)

    assert {:error, :ash_oaskit_not_available} = AshOaskit.load(domains: [Example.Domain])
  end

  for {version, expected, name_schema} <- [
        {"3.0", "3.0.3", %{"type" => "string", "nullable" => true}},
        {"3.1", "3.1.0", %{"type" => ["string", "null"]}}
      ] do
    @version version
    @expected expected
    @name_schema name_schema

    test "generates OpenAPI #{@version} schemas and forwards resource scope through a build" do
      spec = build_spec(@version, :all)
      assert spec["info"] == %{"title" => "Real domain", "version" => "2.0"}
      assert spec["openapi"] == @expected
      assert spec["paths"] == %{}
      attributes = spec["components"]["schemas"]["ResourceAttributes"]
      assert attributes["properties"]["name"] == @name_schema
      assert Oaskit.SpecValidator.validate!(spec)

      routed = build_spec(@version, :routed)
      assert routed["openapi"] == @expected
      assert routed["components"]["schemas"] == %{}
      assert routed["paths"] == %{}
      assert Oaskit.SpecValidator.validate!(routed)
    end
  end

  defp build_spec(version, scope) do
    assert {:ok, result} =
             Build.run(
               write: false,
               modules: [],
               guide_bases: [],
               livebook_base: "missing",
               changelog_source: nil,
               open_api_adapter: AshOaskit,
               domains: [Domain],
               title: "Default title",
               api_version: "2.0",
               open_api_options: [title: "Real domain", version: version, resource_scope: scope]
             )

    result.openapi
  end
end

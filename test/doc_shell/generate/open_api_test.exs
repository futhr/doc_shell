defmodule DocShell.Generate.OpenApiTest do
  @moduledoc false

  use ExUnit.Case, async: true

  alias DocShell.Generate.OpenApi
  alias DocShell.Generate.OpenApi.Adapters.OpenApiSpex
  alias DocShell.Generate.OpenApi.Adapters.RawJson

  doctest DocShell.Generate.OpenApi

  defmodule ReplyAdapter do
    @behaviour DocShell.Generate.OpenApi.Adapter

    @impl DocShell.Generate.OpenApi.Adapter
    def load(opts), do: Keyword.fetch!(opts, :reply)
  end

  defmodule RaisingAdapter do
    @behaviour DocShell.Generate.OpenApi.Adapter

    @impl DocShell.Generate.OpenApi.Adapter
    def load(_), do: raise("adapter exploded")
  end

  defmodule BadSpecModule do
    @spec spec() :: :not_a_map
    def spec, do: :not_a_map
  end

  describe "extract/2" do
    test "loads a document through a conforming adapter" do
      spec = %{"openapi" => "3.1.0", "info" => %{"title" => "Test"}, "paths" => %{}}

      assert {:ok, ^spec} = OpenApi.extract(RawJson, spec: spec)
    end

    test "distinguishes an unavailable module from a missing callback" do
      assert {:error, :nofile} = OpenApi.extract(__MODULE__.MissingAdapter, [])
      assert {:error, :invalid_adapter} = OpenApi.extract(Enum, [])
    end

    test "reports a malformed reply even when the callback returns false" do
      for reply <- [false, nil, :ok, {:ok, "not a map"}, {:ok, []}] do
        assert {:error, :invalid_openapi_source} = OpenApi.extract(ReplyAdapter, reply: reply)
      end

      assert {:error, false} = OpenApi.extract(ReplyAdapter, reply: {:error, false})
    end

    test "normalizes an adapter exception into an error tuple" do
      assert {:error, {:openapi_adapter_failed, "adapter exploded"}} =
               OpenApi.extract(RaisingAdapter, [])
    end

    test "preserves an error the adapter itself returned" do
      assert {:error, :invalid_open_api_spex_spec} =
               OpenApi.extract(OpenApiSpex, module: BadSpecModule)
    end
  end

  describe "validate/1" do
    test "accepts string or atom openapi keys for 3.0 and 3.1" do
      assert :ok = OpenApi.validate(%{"openapi" => "3.1.0"})
      assert :ok = OpenApi.validate(%{openapi: "3.0.0"})
    end

    test "rejects anything that is not a supported OpenAPI document" do
      assert {:error, :invalid_openapi_document} = OpenApi.validate(%{"paths" => %{}})
      assert {:error, :invalid_openapi_document} = OpenApi.validate(%{"openapi" => "2.0.0"})
      assert {:error, :invalid_openapi_document} = OpenApi.validate(%{"openapi" => "3.3.0"})
      assert {:error, :invalid_openapi_document} = OpenApi.validate(%{"openapi" => "3.1.x"})
    end
  end

  test "raw adapters preserve OpenAPI 3.2 documents" do
    spec = %{
      "openapi" => "3.2.0",
      "info" => %{"title" => "API", "version" => "1"},
      "paths" => %{},
      "query" => %{"description" => "preserve extensions"}
    }

    assert {:ok, ^spec} = OpenApi.extract(DocShell.Generate.OpenApi.Adapters.RawJson, spec: spec)
    assert :ok = OpenApi.validate(%{openapi: "3.2.1"})
    assert {:error, :invalid_openapi_document} = OpenApi.validate(%{"openapi" => "4.0.0"})
  end
end

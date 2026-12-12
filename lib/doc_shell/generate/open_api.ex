defmodule DocShell.Generate.OpenApi do
  @moduledoc """
  Loads an OpenAPI document through an adapter and checks its version and JSON encoding.

  Choose `DocShell.Generate.OpenApi.Adapters.AshOaskit` for Ash domains,
  `DocShell.Generate.OpenApi.Adapters.OpenApiSpex` for a spec module, or
  `DocShell.Generate.OpenApi.Adapters.RawJson` for a map or JSON file.
  Other sources implement `DocShell.Generate.OpenApi.Adapter`. See the
  [OpenAPI adapters notebook](openapi-adapters.html) for a complete example.

  `extract/2` passes the options to `load/1` and returns the original map
  after validation. It accepts OpenAPI 3.0, 3.1 and 3.2 and checks for
  unencodable values and duplicate encoded keys. The source library owns
  full schema validation.

  ## Errors

    * `{:error, :nofile}` — the adapter module could not be loaded
    * `{:error, :invalid_adapter}` — the loaded module does not export `load/1`
    * `{:error, :invalid_openapi_source}` — the adapter returned something
      other than `{:ok, map}` or `{:error, reason}`
    * `{:error, :invalid_openapi_document}` — no usable `openapi` version key
    * `{:error, {:invalid_openapi_json, reason}}` — the document cannot be encoded unambiguously
    * `{:error, {:openapi_adapter_failed, message}}` — the adapter raised
    * anything the adapter itself returned as `{:error, reason}`
  """

  @doc """
  Loads the OpenAPI document from `adapter`, passing `opts` through to it.

  Guards against a missing, non-conforming, or raising adapter, and rejects
  documents that do not identify as OpenAPI 3.0, 3.1, or 3.2.
  """
  @spec extract(module(), keyword()) :: {:ok, map()} | {:error, term()}
  def extract(adapter, opts) when is_atom(adapter) and is_list(opts) do
    with {:module, _} <- Code.ensure_loaded(adapter),
         :ok <- check_callback(adapter),
         {:ok, spec} when is_map(spec) <- safe_load(adapter, opts),
         :ok <- validate(spec) do
      {:ok, spec}
    else
      {:error, _} = error -> error
      _ -> {:error, :invalid_openapi_source}
    end
  end

  @doc """
  Checks that a map identifies itself as an OpenAPI 3.0, 3.1, or 3.2 document.

  Accepts either a string or atom `openapi` key and checks that the map
  can be encoded as JSON. Use the source library for schema validation.

  ## Examples

      iex> DocShell.Generate.OpenApi.validate(%{"openapi" => "3.1.0"})
      :ok

      iex> DocShell.Generate.OpenApi.validate(%{openapi: "3.0.3"})
      :ok

      iex> DocShell.Generate.OpenApi.validate(%{"swagger" => "2.0"})
      {:error, :invalid_openapi_document}
  """
  @spec validate(term()) :: :ok | {:error, term()}
  def validate(spec) when is_map(spec) do
    case Map.get(spec, "openapi") || Map.get(spec, :openapi) do
      version when is_binary(version) ->
        with :ok <- validate_version(version), do: validate_json(spec)

      _ ->
        {:error, :invalid_openapi_document}
    end
  end

  def validate(_), do: {:error, :invalid_openapi_document}

  defp validate_json(spec) do
    case DocShell.Json.Canonical.encode(spec) do
      {:ok, _} -> :ok
      {:error, reason} -> {:error, {:invalid_openapi_json, reason}}
    end
  end

  defp validate_version(version) do
    case Version.parse(version) do
      {:ok, %Version{major: 3, minor: minor}} when minor in [0, 1, 2] -> :ok
      _ -> {:error, :invalid_openapi_document}
    end
  end

  defp check_callback(adapter) do
    if function_exported?(adapter, :load, 1), do: :ok, else: {:error, :invalid_adapter}
  end

  defp safe_load(adapter, opts) do
    adapter.load(opts)
  rescue
    error -> {:error, {:openapi_adapter_failed, Exception.message(error)}}
  end
end

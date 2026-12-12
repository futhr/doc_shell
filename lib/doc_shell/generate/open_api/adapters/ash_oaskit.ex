defmodule DocShell.Generate.OpenApi.Adapters.AshOaskit do
  @moduledoc """
  Generates an OpenAPI document from Ash domains using [AshOaskit](https://hexdocs.pm/ash_oaskit).

  Install `:ash_oaskit` in the host application and configure the domains
  you want to document.

      config :doc_shell,
        open_api_adapter: DocShell.Generate.OpenApi.Adapters.AshOaskit,
        domains: [MyApp.Blog, MyApp.Accounts],
        title: "My API",
        api_version: "1.0.0"

  Options in `:open_api_options` override the build's adapter defaults.
  For example, `open_api_options: [version: "3.0", resource_scope: :routed]`
  selects OpenAPI 3.0 and starts with resources that contribute JSON:API
  routes. `:api_version` sets the version of the API in `info.version`.

  With an empty domain list, the adapter returns a placeholder OpenAPI 3.1
  document with the configured title, API version and security schemes.
  This case does not load AshOaskit.

  With domains configured, the adapter calls `AshOaskit.spec/1` at runtime.
  A missing dependency returns `{:error, :ash_oaskit_not_available}`.
  A raised exception returns `{:error, {:ash_oaskit_spec_failed, message}}`.
  """

  @behaviour DocShell.Generate.OpenApi.Adapter

  @impl DocShell.Generate.OpenApi.Adapter
  def load(opts) do
    case Keyword.get(opts, :domains, []) do
      [] -> empty_spec(opts)
      _ -> load_ash_oaskit(opts)
    end
  end

  defp empty_spec(opts) do
    {:ok,
     %{
       "openapi" => "3.1.0",
       "info" => %{
         "title" => opts[:title] || "Documentation",
         "version" => opts[:api_version] || "0.1.0"
       },
       "paths" => %{},
       "components" => %{"securitySchemes" => opts[:security_schemes] || %{}}
     }}
  end

  defp load_ash_oaskit(opts) do
    dependency = Module.safe_concat([AshOaskit])

    case Code.ensure_loaded?(dependency) and function_exported?(dependency, :spec, 1) do
      true -> {:ok, dependency.spec(opts)}
      false -> {:error, :ash_oaskit_not_available}
    end
  rescue
    error -> {:error, {:ash_oaskit_spec_failed, Exception.message(error)}}
  end
end

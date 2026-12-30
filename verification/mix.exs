defmodule DocShell.Verification.MixProject do
  use Mix.Project

  def project do
    [
      app: :doc_shell_verification,
      version: "0.1.0",
      elixir: "~> 1.20",
      elixirc_paths: ["lib" | sources()],
      deps: [
        # The production search entry implements Jason.Encoder.
        {:jason, "~> 1.4", runtime: false},
        # Prove the escape and admission bounds without shipping a solver.
        {:sequent, "0.1.0-dev.1", runtime: false}
      ]
    ]
  end

  defp sources do
    for file <-
          ~w(json.ex presentation/limits.ex presentation/site_search_entry.ex presentation/search_adapter/json/budget.ex),
        do: Path.expand("../lib/doc_shell/#{file}", __DIR__)
  end
end

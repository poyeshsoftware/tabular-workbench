defmodule RowContract.MixProject do
  use Mix.Project

  def project do
    [
      app: :row_contract,
      version: "0.2.1",
      elixir: "~> 1.14",
      description:
        "Check fields and cross-field constraints on lazy streams of maps. Count issues by rule and retain bounded samples without copying rejected values.",
      source_url: "https://github.com/poyeshsoftware/tabular-workbench",
      package: [
        files: ~w(lib examples mix.exs README.md LICENSE CHANGELOG.md),
        licenses: ["MIT"],
        links: %{
          "Practice log · Backgammon board" => "https://boardgammon.com/",
          "Practice log · Chess board" => "https://boardgammon.com/chess/",
          "Source" => "https://github.com/poyeshsoftware/tabular-workbench/tree/main/contract"
        }
      ],
      docs: [main: "readme", extras: ["README.md"]],
      deps: [{:ex_doc, "~> 0.38", only: :dev, runtime: false}]
    ]
  end
end

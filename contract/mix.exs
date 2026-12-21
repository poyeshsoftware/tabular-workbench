defmodule RowContract.MixProject do
  use Mix.Project

  def project do
    [
      app: :row_contract,
      version: "0.1.0",
      elixir: "~> 1.14",
      description:
        "Validate parsed maps lazily with named rules, row numbers and bounded error samples",
      source_url: "https://github.com/poyeshsoftware/tabular-workbench",
      package: [
        licenses: ["MIT"],
        links: %{
          "Source" => "https://github.com/poyeshsoftware/tabular-workbench/tree/main/contract"
        }
      ],
      docs: [main: "readme", extras: ["README.md"]],
      deps: [{:ex_doc, "~> 0.38", only: :dev, runtime: false}]
    ]
  end
end

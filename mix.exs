defmodule HexpmMcp.MixProject do
  use Mix.Project

  @version "0.3.14"
  @source_url "https://github.com/joshrotenberg/hexpm-mcp"

  def project do
    [
      app: :hexpm_mcp,
      version: @version,
      elixir: "~> 1.18",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      aliases: aliases(),
      elixirc_paths: elixirc_paths(Mix.env()),
      releases: releases(),
      tinfoil: tinfoil(),
      description: description(),
      package: package(),
      source_url: @source_url,
      docs: docs(),
      dialyzer: [plt_file: {:no_warn, "_build/dev/dialyxir_#{System.otp_release()}.plt"}],
      test_coverage: [tool: ExCoveralls]
    ]
  end

  def application do
    [
      extra_applications: [:logger],
      mod: {HexpmMcp.Application, []}
    ]
  end

  def cli do
    [
      preferred_envs: [
        quality: :test,
        coveralls: :test,
        "coveralls.detail": :test,
        "coveralls.html": :test,
        "coveralls.json": :test
      ]
    ]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  defp description do
    "MCP server for hex.pm and hexdocs.pm: search, inspect, compare, audit, and " <>
      "discover Elixir/Erlang packages, browse docs, and check dependencies for vulnerabilities."
  end

  defp package do
    [
      licenses: ["MIT"],
      links: %{
        "GitHub" => @source_url,
        "Changelog" => "#{@source_url}/blob/main/CHANGELOG.md",
        "Docs" => "https://hexdocs.pm/hexpm_mcp"
      },
      maintainers: ["Josh Rotenberg"],
      # priv holds the plugin HexpmMcp.Init embeds at compile time; without it
      # the package does not compile as a dependency.
      files: ~w(lib priv mix.exs README.md CHANGELOG.md LICENSE .formatter.exs)
    ]
  end

  defp docs do
    [
      main: "readme",
      source_ref: "v#{@version}",
      source_url: @source_url,
      extras: ["README.md", "CHANGELOG.md"]
    ]
  end

  defp deps do
    [
      # Held to 0.4.x: before 1.0, snodo's minor versions carry breaking
      # changes. 0.4.3 keeps native listener connections alive between
      # requests, which is why the HTTP tests send `Connection: close`.
      # SNODO_PATH=../snodo uses a local checkout for both packages.
      snodo_dep(:snodo, "."),
      snodo_dep(:snodo_jsv, "integrations/schema_jsv", optional: true),
      # 0.2.1 for Cheer.parse/3 and Cheer.argv/0; 0.2.0 has neither.
      dep(:cheer, "~> 0.2.1", "CHEER_PATH"),
      {:req, "~> 0.6"},
      {:floki, "~> 0.37"},
      {:jason, "~> 1.4"},
      {:tinfoil,
       github: "joshrotenberg/tinfoil",
       ref: "cbbebd8628756aa5b9fd3c09312a2cdeb0118828",
       runtime: false},
      {:bypass, "~> 2.1", only: :test},
      {:excoveralls, "~> 0.18", only: :test},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false},
      {:ex_doc, "~> 0.40", only: :dev, runtime: false}
    ]
  end

  # `mix quality` is the gate: CI runs it, and so should you before a push.
  defp aliases do
    [
      quality: [
        "hex.audit",
        "deps.unlock --check-unused",
        "format --check-formatted",
        "compile --warnings-as-errors",
        "credo --strict",
        "test --warnings-as-errors"
      ],
      "quality.types": ["dialyzer"]
    ]
  end

  # Resolve a dependency against a local checkout when the given env var is set.
  #
  #     CHEER_PATH=../cheer mix deps.get
  #
  defp dep(app, requirement, env_var, opts \\ []) do
    case System.get_env(env_var) do
      nil -> {app, requirement, opts}
      path -> {app, [path: path] ++ opts}
    end
  end

  # snodo and snodo_jsv are released together, so one checkout serves both.
  #
  #     SNODO_PATH=../snodo mix deps.get
  #
  defp snodo_dep(app, subdir, opts \\ []) do
    case System.get_env("SNODO_PATH") do
      nil -> {app, "~> 0.4.3", opts}
      root -> {app, [path: Path.join(root, subdir)] ++ opts}
    end
  end

  defp releases do
    steps =
      if System.get_env("TINFOIL_RELEASE_TAR") == "1", do: [:assemble, :tar], else: [:assemble]

    [hexpm_mcp: [applications: [runtime_tools: :permanent], steps: steps]]
  end

  defp tinfoil do
    docs = "share/doc/hexpm_mcp"
    extras = ["LICENSE", %{source: "README.md", dest: "#{docs}/README.md"}]

    extras =
      case System.get_env("TINFOIL_MACOS_PREFIX") do
        nil ->
          extras

        prefix ->
          extras ++
            [
              %{
                source: Path.join(prefix, "openssl-LICENSE.txt"),
                dest: "#{docs}/OpenSSL-LICENSE.txt"
              }
            ]
      end

    [
      targets: [:linux_x86_64, :linux_arm64, :darwin_arm64, :darwin_x86_64, :windows_x86_64],
      min_macos: "14.0",
      trigger: :workflow_call,
      github: [repo: "joshrotenberg/hexpm-mcp"],
      extra_artifacts: extras,
      ci: [
        elixir_version: "1.19",
        otp_version: "28.5.0.6",
        alpine_image: "elixir:1.19.7-otp-28-alpine",
        macos_source: [script: "scripts/build_macos_toolchain.sh", prefix: "hexpm-beam"],
        runners: %{darwin_arm64: "macos-26", darwin_x86_64: "macos-26-intel"},
        verify_runners: %{"macos-26" => "macos-15", "macos-26-intel" => "macos-15-intel"},
        verify: "scripts/verify_tinfoil_release.sh"
      ]
    ]
  end
end

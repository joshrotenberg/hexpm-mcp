defmodule HexpmMcp.CLI do
  @moduledoc """
  Command-line interface for the server.

  The OTP application callback is the entry point. This module turns argv
  into configuration so the callback can build its supervision tree.

  `Cheer.parse/3` resolves and validates arguments without invoking a command
  handler. This lets the same code configure a long-running server and
  dispatch the one-shot commands.
  """

  use Cheer.Command

  alias HexpmMcp.Standalone

  require Logger

  # Kept in lockstep with mix.exs and resolved at compile time, matching
  # HexpmMcp.MCP.Server. There is no Mix at runtime in a release.
  @version Mix.Project.config()[:version]

  command "hexpm_mcp" do
    about("MCP server for hex.pm and hexdocs.pm")
    version(@version)
    parse_only()
    # Serving is the default. Without this, a command with subcommands prints
    # help when argv names none, so `hexpm_mcp --transport stdio` would exit.
    args_conflicts_with_subcommands(true)

    after_help("""
    The default transport depends on how the server was started: stdio for the
    standalone binary, http otherwise. Pass --transport to be explicit, or set
    HEXPM_MCP_TRANSPORT=stdio|http where arguments cannot be passed (a Mix
    release's `bin/hexpm_mcp start` drops them). --transport wins over the
    environment variable.

    The http transport serves MCP at /mcp, e.g. http://localhost:8765/mcp.
    """)

    option(:transport,
      type: :string,
      short: :t,
      choices: ["stdio", "http"],
      help: "Transport to serve on"
    )

    option(:port,
      type: :integer,
      short: :p,
      help: "Port for the http transport (default: 8765)"
    )

    subcommand(HexpmMcp.CLI.Init)
  end

  @doc """
  Resolve argv into the server configuration.

  Returns `{:serve, opts}` to start, `{:init, args}` for the `init` subcommand,
  `:handled` when Cheer already printed help or version, and `:usage_error`
  when it already printed a usage error.

  The launcher passes arguments through to the OTP application.
  """
  @spec parse() :: {:serve, keyword()} | {:init, map()} | :handled | :usage_error
  def parse do
    case Cheer.parse(__MODULE__, System.argv(), prog: "hexpm_mcp") do
      {:ok, __MODULE__, args} -> {:serve, config(args)}
      {:ok, HexpmMcp.CLI.Init, args} -> {:init, args}
      :handled -> :handled
      {:error, :usage} -> :usage_error
    end
  end

  @doc """
  Turn parsed arguments into server configuration.

  A `nil` transport falls back to `HEXPM_MCP_TRANSPORT` (`stdio` or `http`),
  then to the runtime's default. A `nil` port defers to app config, which
  `runtime.exs` populates from `HEXPM_MCP_PORT` in prod.

  `env` defaults to the process environment; tests pass a map.

  The environment variable exists because a Mix release's `bin/hexpm_mcp
  start` runs `elixir --no-halt` without forwarding any arguments, so
  `--transport` cannot reach a plain release.
  """
  @spec config(map(), %{optional(String.t()) => String.t()}) :: keyword()
  def config(args, env \\ System.get_env()) do
    [transport: transport(args[:transport], env), port: args[:port]]
  end

  defp transport("stdio", _env), do: :stdio
  defp transport("http", _env), do: :http
  defp transport(nil, env), do: env_transport(env["HEXPM_MCP_TRANSPORT"])

  defp env_transport(nil), do: default_transport()

  defp env_transport(value) do
    case value |> String.trim() |> String.downcase() do
      "stdio" ->
        :stdio

      "http" ->
        :http

      "" ->
        default_transport()

      other ->
        Logger.warning("ignoring HEXPM_MCP_TRANSPORT=#{inspect(other)}: expected stdio or http")

        default_transport()
    end
  end

  # A downloaded binary is a local MCP server, so stdio is the useful default
  # there. Everything else keeps the http default the Fly deployment relies on.
  defp default_transport do
    if Standalone.binary_path(), do: :stdio, else: :http
  end
end

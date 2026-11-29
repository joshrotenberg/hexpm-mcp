defmodule HexpmMcp.MCP.Tools.Downloads do
  @moduledoc """
  Get download statistics for a hex.pm package.
  """

  use Snodo.Tool.Simple, name: "downloads", description: "Get package download statistics"

  annotations(%{"readOnlyHint" => true, "openWorldHint" => true})

  alias HexpmMcp.Formatter

  argument("name", :string, required: true, description: "Package name on hex.pm")

  @impl true
  def call(%{"name" => name}, _context) do
    case HexpmMcp.get_downloads(name) do
      {:ok, data} ->
        {:ok, Snodo.Result.text(Formatter.format_downloads(data))}

      {:error, :not_found} ->
        {:ok, Snodo.Result.error("Package '#{name}' not found.")}

      {:error, reason} ->
        {:ok, Snodo.Result.error("Failed to get downloads: #{inspect(reason)}")}
    end
  end
end

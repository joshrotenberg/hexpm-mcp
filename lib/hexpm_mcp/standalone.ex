defmodule HexpmMcp.Standalone do
  @moduledoc false

  def binary_path do
    case System.get_env("TINFOIL_BIN_PATH") do
      nil -> nil
      path -> if Path.type(path) == :absolute, do: path
    end
  end
end

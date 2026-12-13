defmodule HexpmMcp.Standalone do
  @moduledoc false

  def argv do
    if tinfoil_path(), do: System.argv(), else: Cheer.argv()
  end

  def running? do
    tinfoil_path() != nil or
      (Code.ensure_loaded?(Burrito.Util) and Burrito.Util.running_standalone?())
  end

  def binary_path do
    tinfoil_path() || burrito_path()
  end

  defp tinfoil_path do
    case System.get_env("TINFOIL_BIN_PATH") do
      nil -> nil
      path -> if Path.type(path) == :absolute, do: path
    end
  end

  defp burrito_path do
    if Code.ensure_loaded?(Burrito.Util.Args) do
      case Burrito.Util.Args.get_bin_path() do
        :not_in_burrito -> nil
        path -> path
      end
    end
  end
end

defmodule Settings do
  def load(path) do
    with {:ok, text} <- read(path),
         {:ok, settings} <- decode(text) do
      check(settings)
    end
  end

  # どの段階で失敗したかを、理由の1つ目に入れる
  defp read(path) do
    case File.read(path) do
      {:ok, text} -> {:ok, text}
      {:error, reason} -> {:error, {:read, reason}}
    end
  end

  defp decode(text) do
    case String.split(String.trim(text), "=") do
      ["port", value] -> {:ok, %{port: value}}
      _ -> {:error, {:decode, text}}
    end
  end

  defp check(%{port: value}) do
    case Integer.parse(value) do
      {port, ""} when port in 1..65_535 -> {:ok, %{port: port}}
      _ -> {:error, {:check, value}}
    end
  end
end

path = Path.join(System.tmp_dir!(), "config_#{System.pid()}.txt")
IO.inspect(Settings.load(path))

for text <- ["port=4000", "port 4000", "port=abc"] do
  File.write!(path, text)
  IO.inspect(Settings.load(path))
end

File.rm!(path)

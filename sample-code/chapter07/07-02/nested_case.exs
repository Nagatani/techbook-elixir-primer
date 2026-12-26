defmodule Entry do
  def parse(line) do
    case String.split(line, ",") do
      [name, text] ->
        case Integer.parse(text) do
          {age, ""} ->
            if age in 0..120,
              do: {:ok, {name, age}},
              else: {:error, :out_of_range}

          _ ->
            {:error, :not_a_number}
        end

      _ ->
        {:error, :bad_format}
    end
  end
end

for line <- ["花子,20", "花子", "太郎,二十", "次郎,999"] do
  IO.inspect(Entry.parse(line))
end

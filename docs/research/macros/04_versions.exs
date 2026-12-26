# mix.exs に書く、バージョンの条件の意味（16章）
versions = ["0.7.5", "0.7.9", "0.8.0", "1.0.0", "1.4.0", "2.0.0"]

for requirement <- ["~> 0.7", "~> 0.7.5", "~> 1.0", ">= 1.0.0"] do
  matched = Enum.filter(versions, &Version.match?(&1, requirement))
  IO.puts("#{String.pad_trailing(requirement, 9)} #{inspect(matched)}")
end

IO.inspect(Version.match?("2.0.0-rc.0", "~> 2.0"), label: "正式版の前の版")

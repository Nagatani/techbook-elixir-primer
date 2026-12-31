# 課題1: 実行する前に、4つの結果を紙に書く

IO.inspect("abc" == ~c"abc", label: "ア")
IO.inspect(:lists.reverse([1, 2, 3]), label: "イ")
IO.inspect(Version.match?("1.9.0", "~> 1.2"), label: "ウ")
IO.inspect(Version.match?("1.9.0", "~> 1.2.0"), label: "エ")

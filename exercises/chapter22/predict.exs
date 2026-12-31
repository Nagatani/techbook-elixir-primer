# 課題1: 実行する前に、読み替えと結果を紙に書く

file = Path.join(__DIR__, "predict.erl")
{:ok, module, code} = :compile.file(~c"#{file}", [:binary, :report])
{:module, ^module} = :code.load_binary(module, ~c"#{file}", code)

IO.inspect(:predict.a([3, 1, 2]), label: "ア")
IO.inspect(:predict.b({:ok, 5}), label: "イ")
IO.inspect(:predict.b(:closed), label: "ウ")

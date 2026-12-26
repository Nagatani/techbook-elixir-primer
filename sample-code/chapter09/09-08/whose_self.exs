receive_answer = fn label ->
  receive do
    {:answer, value} -> IO.puts("#{label}: #{value}が届いた")
  after
    100 -> IO.puts("#{label}: 何も届かない")
  end
end

# 新しいプロセスのなかの self() は、新しいプロセス自身を指す
spawn(fn -> send(self(), {:answer, 42}) end)
receive_answer.("なかで self() を呼ぶ")

# 先に自分の宛先を取り出し、関数に覚えさせる
parent = self()
spawn(fn -> send(parent, {:answer, 42}) end)
receive_answer.("外で取り出しておく")

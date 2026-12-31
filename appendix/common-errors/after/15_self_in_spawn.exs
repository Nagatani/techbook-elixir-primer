parent = self()
spawn(fn -> send(parent, {:result, 3}) end)

receive do
  {:result, count} -> IO.puts("#{count}票")
after
  100 -> IO.puts("返事が来ない")
end

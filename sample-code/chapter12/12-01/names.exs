defmodule Room do
  use Agent

  def start_link(id) do
    Agent.start_link(fn -> [] end, name: name(id))
  end

  def say(id, text), do: Agent.update(name(id), &[text | &1])
  def history(id), do: Agent.get(name(id), &Enum.reverse/1)

  # idは文字列のまま使う。アトムは増えない
  defp name(id), do: {:via, Registry, {Rooms, id}}
end

{:ok, _} = Registry.start_link(keys: :unique, name: Rooms)
{:ok, _} = Room.start_link("雑談")
{:ok, pid} = Room.start_link("質問")

Room.say("質問", "RegistryとGenServerの関係は？")
Room.say("質問", "名前からプロセスを探す台帳です")
IO.inspect(Room.history("質問"))

# 同じ名前では、2つ起動できない
{:error, {:already_started, ^pid}} = Room.start_link("質問")

# プロセスが終わると、名前も消える
IO.inspect(Registry.count(Rooms), label: "登録の数")
Agent.stop(pid)
Process.sleep(20)
IO.inspect(Registry.count(Rooms), label: "終わったあと")

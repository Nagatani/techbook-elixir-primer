# 課題2: 2人が並んだのに、待っている人が増えない。1か所だけ直す

defmodule WaitingList do
  use GenServer

  def start_link, do: GenServer.start_link(__MODULE__, [])
  def join(pid, name), do: GenServer.call(pid, {:join, name})
  def names(pid), do: GenServer.call(pid, :names)

  @impl true
  def init(names), do: {:ok, names}

  @impl true
  def handle_call({:join, name}, _from, names) do
    new_names = names ++ [name]
    {:reply, {:ok, length(new_names)}, names}
  end

  def handle_call(:names, _from, names), do: {:reply, names, names}
end

{:ok, pid} = WaitingList.start_link()
IO.inspect(WaitingList.join(pid, "花子"), label: "花子の順番")
IO.inspect(WaitingList.join(pid, "太郎"), label: "太郎の順番")
IO.inspect(WaitingList.names(pid), label: "待っている人")

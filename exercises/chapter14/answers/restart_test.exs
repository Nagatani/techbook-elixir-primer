Logger.configure(level: :none)
ExUnit.start()

defmodule Named do
  use Agent

  def start_link(reporter) do
    Agent.start_link(
      fn ->
        send(reporter, {:started, self()})
        0
      end,
      name: __MODULE__
    )
  end
end

defmodule RestartTest do
  use ExUnit.Case

  test "落ちたら、新しいプロセスに置き換わる" do
    start_supervised!({Named, self()})
    assert_receive {:started, old}

    ref = Process.monitor(old)
    Process.exit(old, :kill)

    # 終わったことと、起動し直されたことを、知らせで待つ
    assert_receive {:DOWN, ^ref, :process, ^old, :killed}
    assert_receive {:started, new}
    assert new != old
  end
end

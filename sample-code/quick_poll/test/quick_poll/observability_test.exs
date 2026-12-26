defmodule QuickPoll.ObservabilityTest do
  use QuickPoll.DataCase, async: false
  import QuickPoll.PollHelpers

  alias QuickPoll.{Diagnostics, JSONFormatter}

  setup do
    stop_polls_on_exit()
  end

  test "投票の結果と時間が、計測のイベントになる" do
    ref =
      :telemetry_test.attach_event_handlers(self(), [
        [:quick_poll, :vote, :stop]
      ])

    on_exit(fn -> :telemetry.detach(ref) end)
    id = create_poll()

    :ok = QuickPoll.vote(id, "花子", "寿司")

    assert_receive {[:quick_poll, :vote, :stop], ^ref, %{duration: time},
                    %{result: :ok}}

    assert time > 0

    {:error, _} = QuickPoll.vote(id, "花子", "ラーメン")

    assert_receive {[:quick_poll, :vote, :stop], ^ref, _,
                    %{result: :unknown_option}}
  end

  test "メッセージがたまっているプロセスを、名前つきで見つける" do
    id = create_poll()
    {:ok, server} = QuickPoll.ensure_started(id)
    :ok = :sys.suspend(server)
    for n <- 1..30, do: send(server, {:noise, n})

    assert [%{pid: ^server, queue: 30, name: name} | _] =
             Diagnostics.busiest(5)

    assert name =~ id
    Process.exit(server, :kill)
  end

  describe "JSONFormatter" do
    defp format(msg, meta \\ %{}) do
      event = %{level: :info, msg: msg, meta: Map.put(meta, :time, 0)}

      line =
        event
        |> JSONFormatter.format(%{metadata: [:poll_id]})
        |> IO.iodata_to_binary()

      assert String.ends_with?(line, "\n")
      refute line |> String.trim_trailing("\n") |> String.contains?("\n")
      JSON.decode!(line)
    end

    test "決めた項目だけを出す" do
      assert format({:string, "投票"}, %{poll_id: "a", password: "x"}) ==
               %{
                 "level" => "info",
                 "message" => "投票",
                 "poll_id" => "a",
                 "time" => "1970-01-01T00:00:00.000000Z"
               }
    end

    test "改行や壊れた文字があっても、1行のJSONになる" do
      assert format({:string, "1行目\n2行目"})["message"] == "1行目\n2行目"
      assert is_binary(format({:string, <<"壊", 0xFF>>})["message"])
      assert format({~c"~p", [:ok]})["message"] == "ok"
      assert format({:report, %{a: 1}})["message"] == "%{a: 1}"
    end
  end
end

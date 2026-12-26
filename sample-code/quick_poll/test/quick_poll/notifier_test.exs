defmodule QuickPoll.NotifierTest do
  use QuickPoll.DataCase, async: false
  import QuickPoll.PollHelpers

  alias QuickPoll.Notifier.Webhook

  @moduletag :capture_log

  setup do
    on_exit(fn -> Application.delete_env(:quick_poll, :notifier) end)
    stop_polls_on_exit()
  end

  # 本物の通信をせず、受け手の代わりの関数へ届ける
  defp use_webhook(plug) do
    opts = [url: "http://receiver.test/hook", plug: plug, retry_delay: 1]
    Application.put_env(:quick_poll, :notifier, {Webhook, opts})
    opts
  end

  test "締め切ると、結果がJSONで1回だけ届く" do
    test_pid = self()

    use_webhook(fn conn ->
      {:ok, body, conn} = Plug.Conn.read_body(conn)

      send(
        test_pid,
        {:request, JSON.decode!(body),
         Plug.Conn.get_req_header(conn, "idempotency-key")}
      )

      Plug.Conn.send_resp(conn, 204, "")
    end)

    id = create_poll()
    :ok = QuickPoll.vote(id, "花子", "寿司")
    :ok = QuickPoll.close(id)
    :ok = QuickPoll.close(id)

    key = "poll-closed-" <> id

    assert_receive {:request,
                    %{
                      "id" => ^id,
                      "title" => "昼食",
                      "results" => results
                    }, [^key]}

    assert results == [
             %{"label" => "寿司", "votes" => 1},
             %{"label" => "カレー", "votes" => 0}
           ]

    refute_receive {:request, _, _}, 50
  end

  test "一時的な失敗なら、もう一度送る" do
    {:ok, counter} = Agent.start_link(fn -> 0 end)

    opts =
      use_webhook(fn conn ->
        count = Agent.get_and_update(counter, &{&1 + 1, &1 + 1})
        Plug.Conn.send_resp(conn, if(count < 3, do: 503, else: 200), "")
      end)

    {:ok, poll} = QuickPoll.Poll.new("昼食", ["カレー", "寿司"])
    assert Webhook.closed("id", poll, opts) == :ok
    assert Agent.get(counter, & &1) == 3
  end

  test "直らない失敗は、再送せずに理由を返す" do
    opts = use_webhook(fn conn -> Plug.Conn.send_resp(conn, 400, "") end)
    {:ok, poll} = QuickPoll.Poll.new("昼食", ["カレー", "寿司"])
    assert Webhook.closed("id", poll, opts) == {:error, {:status, 400}}
  end

  test "受け手が返事をしなくても、投票の画面は待たされない" do
    test_pid = self()

    use_webhook(fn conn ->
      send(test_pid, {:waiting, self()})

      receive do
        :continue -> Plug.Conn.send_resp(conn, 200, "")
      end
    end)

    id = create_poll()
    :ok = QuickPoll.close(id)
    assert_receive {:waiting, receiver}
    assert {:ok, %{status: :closed}} = QuickPoll.get(id)

    ref = Process.monitor(receiver)
    send(receiver, :continue)
    assert_receive {:DOWN, ^ref, _, _, _}
  end
end

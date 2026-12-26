defmodule QuickPoll.Notifier.Webhook do
  @moduledoc """
  決められたURLへ、結果をJSONで送る。

  URLは運用する人が設定で決める。利用者が入力したURLへ送る作りにすると、
  サーバーの内側へのアクセスに悪用されるので、別の対策が要る。
  """
  @behaviour QuickPoll.Notifier
  require Logger

  @impl true
  def closed(id, poll, opts) do
    results =
      for {label, votes} <- QuickPoll.Poll.results(poll),
          do: %{label: label, votes: votes}

    defaults = [
      json: %{id: id, title: poll.title, results: results},
      # 再送で2回届いても、受け手が同じ知らせだと見分けられる
      headers: [{"idempotency-key", "poll-closed-" <> id}],
      receive_timeout: 5_000,
      # POSTは、指定しなければ再送されない
      retry: :transient,
      max_retries: 3,
      redirect: false
    ]

    case Req.post(Keyword.merge(defaults, opts)) do
      {:ok, %{status: status}} when status in 200..299 -> :ok
      {:ok, %{status: status}} -> failed(id, {:status, status})
      {:error, error} -> failed(id, error)
    end
  end

  defp failed(id, reason) do
    # URLには秘密の値が含まれることがあるので、記録しない
    message = "結果を知らせられなかった: #{inspect(reason)}"
    Logger.warning(message, poll_id: id)
    {:error, reason}
  end
end

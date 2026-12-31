polls = %{"昼食" => %{status: :open}}

poll = polls["夕食"]
IO.inspect(Map.put(poll, :status, :closed))

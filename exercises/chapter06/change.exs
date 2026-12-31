# 課題3: 本を返す give_back/1 と、貸し出し中かどうかを返す lent?/1 を足す

defmodule Book do
  @enforce_keys [:title]
  defstruct [:title, :borrower]

  def new(title), do: %Book{title: title}
  def lend(%Book{} = book, name), do: %{book | borrower: name}
end

book = Book.new("Elixir入門") |> Book.lend("花子")
IO.inspect(book.borrower)
# 書けたら、次の3行の先頭の # を消す
# IO.inspect(Book.lent?(book))
# IO.inspect(Book.lent?(Book.give_back(book)))
# IO.inspect(book.borrower)

defmodule Book do
  @enforce_keys [:title]
  defstruct [:title, :borrower]

  def new(title), do: %Book{title: title}
  def lend(%Book{} = book, name), do: %{book | borrower: name}
  def give_back(%Book{} = book), do: %{book | borrower: nil}
  def lent?(%Book{} = book), do: book.borrower != nil
end

book = Book.new("Elixir入門") |> Book.lend("花子")
IO.inspect(book.borrower)
IO.inspect(Book.lent?(book))
IO.inspect(Book.lent?(Book.give_back(book)))
IO.inspect(book.borrower)

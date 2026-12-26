sealed interface Message {}
record Vote(String voter, String option) implements Message {}
record Close(int votes) implements Message {}

String describe(Message message) {
    return switch (message) {
        case Vote(var voter, var option) ->
            voter + "が" + option + "に投票";
        case Close(var votes) when votes == 0 -> "票がないまま終了";
        case Close(var votes) -> votes + "票で終了";
    };
}

void main() {
    IO.println(describe(new Vote("花子", "寿司")));
    IO.println(describe(new Close(0)));
    IO.println(describe(new Close(12)));
}

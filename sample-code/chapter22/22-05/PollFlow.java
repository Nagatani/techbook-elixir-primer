enum State { DRAFT, OPEN, CLOSED }

class PollFlow {
    private State state = State.DRAFT;
    private final List<String> votes = new ArrayList<>();
    synchronized String publish() {
        if (state != State.DRAFT) return "公開済み";
        state = State.OPEN;
        return "公開した";
    }

    synchronized String vote(String option) {
        return switch (state) {
            case DRAFT -> "まだ始まっていない";
            case OPEN -> { votes.add(option); yield "受け付けた"; }
            case CLOSED -> "締め切った";
        };
    }

    // 時間がきたら、別のしくみから呼び出してもらう
    synchronized void close() { state = State.CLOSED; }
}

void main() {
    var poll = new PollFlow();
    IO.println(poll.vote("寿司"));
    IO.println(poll.publish() + "、" + poll.vote("寿司"));
    poll.close();
    IO.println(poll.vote("カレー"));
}

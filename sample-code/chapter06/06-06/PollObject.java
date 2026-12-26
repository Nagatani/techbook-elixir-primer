class Poll {
    private final String title;
    private final List<String> options;
    private final Map<String, String> votes = new HashMap<>();
    private boolean closed = false;

    Poll(String title, List<String> options) {
        this.title = title;
        this.options = options;
    }

    void vote(String voter, String option) { votes.put(voter, option); }

    void close() { closed = true; }

    int count(String option) {
        return Collections.frequency(votes.values(), option);
    }
}

void main() {
    var poll = new Poll("昼食", List.of("カレー", "寿司"));
    poll.vote("花子", "カレー");
    poll.vote("太郎", "寿司");
    poll.vote("花子", "寿司");
    IO.println("寿司: " + poll.count("寿司") + "票");
}

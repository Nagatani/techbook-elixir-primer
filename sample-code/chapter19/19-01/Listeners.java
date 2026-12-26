interface Screen { void show(int votes); }

class Poll {
    private int votes = 0;
    private final List<Screen> screens = new CopyOnWriteArrayList<>();

    void subscribe(Screen screen) { screens.add(screen); }

    synchronized void vote() {
        votes++;
        // 登録された画面を、1つずつ呼び出す
        for (var screen : screens) screen.show(votes);
    }
}

void main() {
    var poll = new Poll();
    poll.subscribe(votes -> IO.println("画面A: " + votes + "票"));
    poll.subscribe(votes -> { throw new IllegalStateException("切断"); });
    poll.subscribe(votes -> IO.println("画面C: " + votes + "票"));
    try {
        poll.vote();
    } catch (IllegalStateException e) {
        IO.println("途中で止まった: " + e.getMessage());
    }
}

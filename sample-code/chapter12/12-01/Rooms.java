class Room {
    private final List<String> history = new ArrayList<>();

    synchronized void say(String text) { history.add(text); }

    synchronized int size() { return history.size(); }
}

class Rooms {
    private final Map<String, Room> rooms = new ConcurrentHashMap<>();

    // なければ作り、あれば同じものを返す
    Room find(String id) {
        return rooms.computeIfAbsent(id, key -> new Room());
    }

    void remove(String id) { rooms.remove(id); }

    int count() { return rooms.size(); }
}

void main() {
    var rooms = new Rooms();
    rooms.find("質問").say("こんにちは");
    rooms.find("質問").say("質問があります");
    IO.println("質問の発言: " + rooms.find("質問").size());
    IO.println("部屋の数: " + rooms.count());
}

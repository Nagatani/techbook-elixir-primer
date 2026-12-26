interface Notifier { void closed(String title); }

// テストのための実装。送る代わりに、呼ばれたことを覚える
class FakeNotifier implements Notifier {
    final List<String> titles = new ArrayList<>();

    public void closed(String title) { titles.add(title); }
}

class PollService {
    private final Notifier notifier;
    private boolean closed = false;

    PollService(Notifier notifier) { this.notifier = notifier; }

    void close() {
        if (closed) return;
        closed = true;
        notifier.closed("昼食");
    }
}

void main() {
    var fake = new FakeNotifier();
    var service = new PollService(fake);
    service.close();
    service.close();
    IO.println("知らせた回数: " + fake.titles.size());
}

class CounterService implements AutoCloseable {
    private int count = 0;
    // 依頼は1本のスレッドが、届いた順に処理する
    private final ExecutorService worker =
        Executors.newSingleThreadExecutor();

    void add(int n) throws Exception {
        worker.submit(() -> { count += n; }).get();
    }

    int value() throws Exception {
        return worker.submit(() -> count).get();
    }

    public void close() { worker.close(); }
}

void main() throws Exception {
    try (var counter = new CounterService()) {
        counter.add(2);
        counter.add(3);
        IO.println("合計: " + counter.value());
    }
}

class Counter {
    int plain = 0;
    final AtomicInteger atomic = new AtomicInteger();
}

void main() {
    var counter = new Counter();
    // 1000個の仮想スレッドが、それぞれ1000回ずつ足す
    try (var executor = Executors.newVirtualThreadPerTaskExecutor()) {
        for (int i = 0; i < 1000; i++) {
            executor.submit(() -> {
                for (int j = 0; j < 1000; j++) {
                    counter.plain++;
                    counter.atomic.incrementAndGet();
                }
            });
        }
    } // すべての仕事が終わるまで待つ
    IO.println("守った合計: " + counter.atomic.get());
    IO.println("失われたか: " + (counter.plain < 1_000_000));
}

record Price(String name, int yen) {}

// 外部サービスへの問い合わせの代わり
Price ask(String name) throws InterruptedException {
    Thread.sleep(200);
    return new Price(name, name.length() * 300);
}

void main() throws Exception {
    var names = List.of("カレー", "寿司", "ラーメン");
    long start = System.nanoTime();

    try (var executor = Executors.newVirtualThreadPerTaskExecutor()) {
        var futures = new ArrayList<Future<Price>>();
        for (var name : names) {
            futures.add(executor.submit(() -> ask(name)));
        }
        for (var future : futures) IO.println(future.get());
    }
    long time = (System.nanoTime() - start) / 1_000_000;
    IO.println("同時に: " + time + "ミリ秒");
}

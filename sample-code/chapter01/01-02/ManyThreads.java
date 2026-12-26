void main() throws InterruptedException {
    int count = 100_000;
    var total = new AtomicLong();
    var threads = new ArrayList<Thread>();
    long start = System.nanoTime();

    // 10万個の仮想スレッドが、共有の合計に値を足す
    for (int i = 1; i <= count; i++) {
        long n = i;
        var t = Thread.startVirtualThread(() -> total.addAndGet(n * 2));
        threads.add(t);
    }
    for (var thread : threads) thread.join();

    long time = (System.nanoTime() - start) / 1_000_000;
    IO.println("合計: " + total.get());
    IO.println("時間: " + time + "ミリ秒");
}

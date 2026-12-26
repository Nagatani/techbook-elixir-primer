void main() throws InterruptedException {
    int cores = Runtime.getRuntime().availableProcessors();

    // 何も待たずに、計算だけを続ける仮想スレッド
    for (int i = 0; i < cores * 2; i++) {
        Thread.startVirtualThread(() -> {
            long n = 0;
            while (true) n++;
        });
    }
    Thread.sleep(100);

    // 新しい仕事を1つ頼み、1秒だけ待つ
    var pong = new CountDownLatch(1);
    Thread.startVirtualThread(pong::countDown);
    boolean done = pong.await(1, TimeUnit.SECONDS);
    IO.println(done ? "応答があった" : "1秒待っても、応答がない");
}

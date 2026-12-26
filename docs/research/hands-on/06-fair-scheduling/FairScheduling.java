public class FairScheduling {
    static void busy(long millis) {
        long end = System.nanoTime() + millis * 1_000_000;
        while (System.nanoTime() < end) {} // I/Oを待たず計算し続ける
    }

    public static void main(String[] args) throws InterruptedException {
        int cores = Runtime.getRuntime().availableProcessors();
        for (int i = 0; i < cores; i++) {
            Thread.startVirtualThread(() -> busy(2000));
        }
        Thread.sleep(100);

        long start = System.nanoTime();
        Thread light = Thread.startVirtualThread(() -> {});
        light.join();
        long waited = (System.nanoTime() - start) / 1_000_000;
        System.out.println("軽い仕事が終わるまで: " + waited + "ミリ秒");
    }
}

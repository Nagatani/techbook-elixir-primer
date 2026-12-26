import java.util.concurrent.LinkedBlockingQueue;

public class ManyThreads {
    public static void main(String[] args) throws InterruptedException {
        int count = 100_000;
        var mailbox = new LinkedBlockingQueue<Integer>();
        long start = System.nanoTime();
        for (int n = 1; n <= count; n++) {
            int value = n * 2;
            Thread.startVirtualThread(() -> mailbox.add(value));
        }
        long sum = 0;
        for (int i = 0; i < count; i++) sum += mailbox.take();
        long millis = (System.nanoTime() - start) / 1_000_000;
        System.out.println("合計: " + sum);
        System.out.println("時間: " + millis + "ミリ秒");
    }
}

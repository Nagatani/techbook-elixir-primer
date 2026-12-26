import java.util.concurrent.Executors;
import java.util.concurrent.atomic.AtomicInteger;

public class SharedCounter {
    static int plain = 0;
    static final AtomicInteger atomic = new AtomicInteger();

    public static void main(String[] args) {
        try (var executor = Executors.newVirtualThreadPerTaskExecutor()) {
            for (int i = 0; i < 1000; i++) {
                executor.submit(() -> {
                    for (int j = 0; j < 1000; j++) {
                        plain++; // 読み取り・加算・書き込みの間に割り込まれる
                        atomic.incrementAndGet();
                    }
                });
            }
        } // 全タスクの完了を待つ
        System.out.println("期待する値: 1000000");
        System.out.println("plain:  " + plain);
        System.out.println("atomic: " + atomic.get());
    }
}

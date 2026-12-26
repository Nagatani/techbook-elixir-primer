import java.util.concurrent.Executors;

public class CrashAndState {
    static class Bank {
        int a = 1000;
        int b = 0;

        synchronized void transfer(int amount, boolean broken) {
            a -= amount;
            if (broken) throw new IllegalStateException("送金の途中で失敗");
            b += amount;
        }
    }

    public static void main(String[] args) {
        Bank bank = new Bank();
        try (var executor = Executors.newVirtualThreadPerTaskExecutor()) {
            // Futureを確認しないと、例外が起きたことにも気付けない
            executor.submit(() -> bank.transfer(300, true));
        }
        System.out.println("a=" + bank.a + ", b=" + bank.b
            + ", 合計=" + (bank.a + bank.b));
    }
}

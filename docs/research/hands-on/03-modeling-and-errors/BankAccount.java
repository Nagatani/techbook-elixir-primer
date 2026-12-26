public class BankAccount {
    static class InsufficientFundsException extends RuntimeException {}

    private int balance;

    BankAccount(int balance) {
        this.balance = balance;
    }

    void withdraw(int amount) {
        if (amount > balance) throw new InsufficientFundsException();
        balance -= amount; // 自分自身を書き換える
    }

    public static void main(String[] args) {
        BankAccount account = new BankAccount(1000);
        account.withdraw(300);
        System.out.println("残高: " + account.balance);
        try {
            account.withdraw(5000);
        } catch (InsufficientFundsException e) {
            System.out.println("残高不足");
        }
    }
}

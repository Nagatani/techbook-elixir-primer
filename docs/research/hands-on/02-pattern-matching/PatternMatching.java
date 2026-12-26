// シールインターフェイスとレコードパターンを使った場合分け
public class PatternMatching {
    sealed interface Payment permits Card, Cash {}
    record Card(String brand, int amount) implements Payment {}
    record Cash(int amount) implements Payment {}

    static String describe(Payment payment) {
        return switch (payment) {
            case Card(var brand, var amount) when amount >= 10_000 ->
                brand + "で高額の支払い: " + amount + "円";
            case Card(var brand, var amount) -> brand + ": " + amount + "円";
            case Cash(var amount) -> "現金: " + amount + "円";
            // defaultは不要。漏れがあればコンパイルエラーになる
        };
    }

    public static void main(String[] args) {
        System.out.println(describe(new Card("VISA", 12_000)));
        System.out.println(describe(new Card("JCB", 500)));
        System.out.println(describe(new Cash(300)));
    }
}

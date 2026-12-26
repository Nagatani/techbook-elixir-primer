int price(int amount, String type, int value) {
    if (type.equals("none")) {
        return amount;
    }
    if (type.equals("rate")) {
        if (value < 0 || value > 100) {
            throw new IllegalArgumentException("割引率: " + value);
        }
        return amount - amount * value / 100;
    }
    if (type.equals("off")) {
        return Math.max(amount - value, 0);
    }
    throw new IllegalArgumentException("種類: " + type);
}

void main() {
    IO.println(price(1000, "rate", 20));
    IO.println(price(1000, "off", 300));
    IO.println(price(1000, "off", 5000));
    IO.println(price(1000, "none", 0));
}

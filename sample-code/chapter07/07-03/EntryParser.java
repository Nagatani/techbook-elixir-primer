record Entry(String name, int age) {}

Entry parse(String line) {
    String[] parts = line.split(",");
    if (parts.length != 2) {
        throw new IllegalArgumentException("形が違う");
    }
    // 数でなければ、parseInt が NumberFormatException を投げる
    int age = Integer.parseInt(parts[1]);
    if (age < 0 || age > 120) {
        throw new IllegalArgumentException("範囲の外");
    }
    return new Entry(parts[0], age);
}

void main() {
    for (var line : List.of("花子,20", "花子", "太郎,二十", "次郎,999")) {
        try {
            IO.println(parse(line));
        } catch (NumberFormatException e) {
            IO.println("数ではない");
        } catch (IllegalArgumentException e) {
            IO.println(e.getMessage());
        }
    }
}

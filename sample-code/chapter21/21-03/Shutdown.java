void main() {
    var database = "データベース";
    IO.println("開始: " + database);
    var web = "Web";
    IO.println("開始: " + web);

    // 終了の合図が届いたら、逆の順番で片付ける
    Runtime.getRuntime().addShutdownHook(new Thread(() -> {
        IO.println("終了: " + web);
        IO.println("終了: " + database);
    }));
}

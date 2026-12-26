class Greeting {
    static String hello(String name) {
        return "こんにちは、" + name + "さん";
    }

    static void main() {
        IO.println(Greeting.hello("花子"));
    }
}

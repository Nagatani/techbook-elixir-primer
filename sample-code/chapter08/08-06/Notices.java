abstract class Notice {
    // 全体の流れは親クラスが決め、本文だけを子クラスに任せる
    String build(String title) {
        return "[QuickPoll] " + body(title);
    }

    abstract String body(String title);
}

class ClosedNotice extends Notice {
    String body(String title) { return title + "は終了しました"; }
}

class OpenedNotice extends Notice {
    String body(String title) { return title + "の受付を始めました"; }
}

void main() {
    IO.println(new OpenedNotice().build("昼食"));
    IO.println(new ClosedNotice().build("昼食"));
}

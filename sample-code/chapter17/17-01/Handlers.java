record Request(String path, Map<String, String> params) {}
record Response(int status, String body) {}

interface Handler { Response handle(Request request); }

// 次の処理を受け取り、前後に仕事を足した処理を返す
Handler withLog(Handler next) {
    return request -> {
        var response = next.handle(request);
        IO.println(request.path() + " -> " + response.status());
        return response;
    };
}

void main() {
    Handler hello = request -> {
        var name = request.params().getOrDefault("name", "名無し");
        return new Response(200, name + "さん");
    };
    var app = withLog(hello);
    var request = new Request("/", Map.of("name", "hanako"));
    IO.println(app.handle(request).body());
}

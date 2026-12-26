import com.sun.net.httpserver.HttpServer;
import java.net.*;
import java.net.http.*;

void main() throws Exception {
    // 受ける側。値を文字に直して返す
    var address = new InetSocketAddress("127.0.0.1", 0);
    var server = HttpServer.create(address, 0);
    server.createContext("/votes", exchange -> {
        byte[] body = "寿司=3".getBytes("UTF-8");
        exchange.sendResponseHeaders(200, body.length);
        exchange.getResponseBody().write(body);
        exchange.close();
    });
    server.start();

    // 頼む側。届いた文字を、値に戻す
    int port = server.getAddress().getPort();
    var uri = URI.create("http://127.0.0.1:" + port + "/votes");
    try (var client = HttpClient.newHttpClient()) {
        var request = HttpRequest.newBuilder(uri).build();
        var text = HttpResponse.BodyHandlers.ofString();
        var parts = client.send(request, text).body().split("=");
        int votes = Integer.parseInt(parts[1]);
        IO.println(parts[0] + ": " + votes + "票");
    }
    server.stop(0);
}

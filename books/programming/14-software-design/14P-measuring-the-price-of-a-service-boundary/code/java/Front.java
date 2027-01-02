import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;
import java.io.IOException;
import java.net.InetSocketAddress;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;
import java.time.Duration;

public class Front {
    private final Connection database;
    private final String worker;
    private final HttpClient downstream = HttpClient.newBuilder()
        .version(HttpClient.Version.HTTP_1_1).connectTimeout(Duration.ofMillis(500)).build();

    Front(Connection database, String worker) {
        this.database = database;
        this.worker = worker;
    }

    void respond(HttpExchange exchange, int status, String text) throws IOException {
        byte[] data = (text + "\n").getBytes(StandardCharsets.US_ASCII);
        exchange.sendResponseHeaders(status, data.length);
        try (var body = exchange.getResponseBody()) { body.write(data); }
    }

    Long unitPrice(String sku) throws SQLException {
        try (var query = database.prepareStatement("SELECT cents FROM item WHERE sku=?")) {
            query.setString(1, sku);
            try (var rows = query.executeQuery()) {
                return rows.next() ? rows.getLong(1) : null;
            }
        }
    }

    void handle(HttpExchange exchange) throws IOException {
        String[] parts = exchange.getRequestURI().getPath().split("/", -1);
        if (parts.length != 4 || !parts[1].equals("quote") || !parts[2].matches("[a-z]{1,12}")
                || !parts[3].matches("[0-9]{1,3}")) {
            respond(exchange, 400, "bad input");
            return;
        }
        long quantity = Long.parseLong(parts[3]);
        if (quantity < 1 || quantity > 100) {
            respond(exchange, 400, "bad input");
            return;
        }
        try {
            Long price = unitPrice(parts[2]);
            if (price == null) {
                respond(exchange, 404, "unknown item");
                return;
            }
            if (worker.equals("local")) {
                respond(exchange, 200, Long.toString(Pricing.total(price, quantity)));
                return;
            }
            var request = HttpRequest.newBuilder(URI.create("http://" + worker + "/price/" + price + "/" + quantity))
                .timeout(Duration.ofMillis(900)).build();
            HttpResponse<String> response;
            try {
                response = downstream.send(request, HttpResponse.BodyHandlers.ofString());
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
                respond(exchange, 503, "price service unavailable");
                return;
            } catch (IOException e) {
                respond(exchange, 503, "price service unavailable");
                return;
            }
            if (response.statusCode() != 200 || !response.body().matches("[0-9]+\\n")) {
                respond(exchange, 503, "price service unavailable");
                return;
            }
            respond(exchange, 200, response.body().strip());
        } catch (SQLException e) {
            respond(exchange, 500, "catalog unavailable");
        }
    }

    public static void main(String[] args) throws Exception {
        var connection = DriverManager.getConnection("jdbc:sqlite:" + args[0]);
        var front = new Front(connection, args[1]);
        var server = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 16);
        server.createContext("/", front::handle);
        server.start();
        System.out.println(server.getAddress().getPort());
    }
}

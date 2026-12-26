// Runs in the Connect container with its own PostgreSQL driver. Read-only.
import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.sql.DriverManager;
import java.time.LocalDate;
import java.time.LocalDateTime;

class JdbcProbe {
    public static void main(String[] args) throws Exception {
        var input = new BufferedReader(new InputStreamReader(System.in, StandardCharsets.UTF_8));
        String url = input.readLine(), user = input.readLine(), password = input.readLine();
        var id = new BigDecimal("18446744073709551615");
        var salary = new BigDecimal("1010.01");
        var date = LocalDate.of(9999, 12, 31);
        var time = date.atTime(23, 59, 59, 999999000);
        String sql = """
            SELECT current_database(), current_schema(), current_user,
                   ?::numeric(20,0), ?::numeric(12,2), ?::date, ?::timestamp(6),
                   (SELECT count(*) FROM public.v_q6_bitemporal_point)
            """;
        try (var db = DriverManager.getConnection(url, user, password)) {
            db.setReadOnly(true);
            try (var statement = db.prepareStatement(sql)) {
                statement.setBigDecimal(1, id);
                statement.setBigDecimal(2, salary);
                statement.setObject(3, date);
                statement.setObject(4, time);
                try (var row = statement.executeQuery()) {
                    if (!row.next() || !"target".equals(row.getString(1))
                            || !"public".equals(row.getString(2)) || !user.equals(row.getString(3))
                            || !id.equals(row.getBigDecimal(4)) || !salary.equals(row.getBigDecimal(5))
                            || !date.equals(row.getObject(6, LocalDate.class))
                            || !time.equals(row.getObject(7, LocalDateTime.class)) || row.getInt(8) != 0) {
                        throw new IllegalStateException("JDBC validation failed");
                    }
                    System.out.println("pgJDBC " + db.getMetaData().getDriverVersion()
                        + " | " + url + " | " + user + " | " + id + " | " + salary + " | " + time);
                }
            }
        }
    }
}

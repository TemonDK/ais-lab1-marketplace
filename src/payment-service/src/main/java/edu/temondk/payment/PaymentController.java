package edu.temondk.payment;

import java.util.Map;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/payments")
public class PaymentController {
  private final JdbcTemplate db;
  public PaymentController(JdbcTemplate db) { this.db = db; }

  @GetMapping("/stats")
  public Map<String, Long> stats() {
    return Map.of("recordedPayments", db.queryForObject("select count(*) from payment_records", Long.class));
  }

  @GetMapping("/{orderId}")
  public Map<String, Object> get(@PathVariable UUID orderId) {
    return db.query("select amount_cents,currency from payment_records where order_id=?::uuid",
      (rs, n) -> Map.<String, Object>of("orderId", orderId.toString(),
        "amountCents", rs.getLong(1), "currency", rs.getString(2), "status", "RECORDED"),
      orderId.toString()).stream().findFirst().orElseThrow(
        () -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Запись не найдена"));
  }
}

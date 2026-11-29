package edu.temondk.order;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Positive;
import jakarta.validation.constraints.Pattern;
import java.util.Map;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/orders")
public class OrderController {
  public record CreateOrder(@NotBlank @Pattern(regexp = "[a-zA-Z0-9-]{3,40}") String buyerId,
                            @Positive long amountCents) {}
  private final JdbcTemplate db;

  public OrderController(JdbcTemplate db) { this.db = db; }

  // One DB transaction owns both the order and the event awaiting publication.
  @Transactional
  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public Map<String, Object> create(@Valid @RequestBody CreateOrder input) {
    String orderId = UUID.randomUUID().toString();
    db.update("insert into orders(order_id,buyer_id,amount_cents) values (?::uuid,?,?)",
      orderId, input.buyerId(), input.amountCents());
    db.update("insert into order_outbox(order_id,buyer_id,amount_cents) values (?::uuid,?,?)",
      orderId, input.buyerId(), input.amountCents());
    return Map.of("orderId", orderId, "status", "CREATED", "amountCents", input.amountCents());
  }

  @GetMapping("/{orderId}")
  public Map<String, Object> get(@PathVariable UUID orderId) {
    return db.query("select buyer_id,amount_cents from orders where order_id=?::uuid",
      (rs, row) -> Map.<String, Object>of("orderId", orderId.toString(),
        "buyerId", rs.getString(1), "amountCents", rs.getLong(2), "status", "CREATED"),
      orderId.toString()).stream().findFirst().orElseThrow(
        () -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Заказ не найден"));
  }
}

package edu.temondk.order;

import edu.temondk.events.OrderCreatedEvent;
import java.time.Instant;
import java.util.List;
import java.util.concurrent.TimeUnit;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.kafka.core.KafkaTemplate;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.support.TransactionTemplate;

@Component
public class OutboxPublisher {
  private static final Logger log = LoggerFactory.getLogger(OutboxPublisher.class);
  private record Pending(long id, String orderId, String buyerId, long amountCents, Instant createdAt) {}
  private final JdbcTemplate db;
  private final TransactionTemplate tx;
  private final KafkaTemplate<String, OrderCreatedEvent> kafka;

  public OutboxPublisher(JdbcTemplate db, TransactionTemplate tx, KafkaTemplate<String, OrderCreatedEvent> kafka) {
    this.db = db;
    this.tx = tx;
    this.kafka = kafka;
  }

  @Scheduled(fixedDelay = 500)
  public void dispatch() {
    for (int i = 0; i < 25; i++) {
      try {
        Boolean sent = tx.execute(status -> {
          List<Pending> rows = db.query(
            "select id,order_id,buyer_id,amount_cents,created_at from order_outbox " +
            "where sent_at is null order by id limit 1 for update skip locked",
            (rs, n) -> new Pending(rs.getLong(1), rs.getString(2), rs.getString(3),
              rs.getLong(4), rs.getTimestamp(5).toInstant()));
          if (rows.isEmpty()) return false;
          Pending row = rows.getFirst();
          OrderCreatedEvent event = new OrderCreatedEvent();
          event.setOrderId(row.orderId());
          event.setBuyerId(row.buyerId());
          event.setAmountCents(row.amountCents());
          event.setCurrency("RUB");
          event.setOccurredAt(row.createdAt());
          try {
            var result = kafka.send("order-created", row.orderId(), event).get(12, TimeUnit.SECONDS);
            db.update("update order_outbox set sent_at=now() where id=?", row.id());
            log.info("ORDER_PUBLISHED orderId={} partition={} offset={}", row.orderId(),
              result.getRecordMetadata().partition(), result.getRecordMetadata().offset());
            return true;
          } catch (Exception ex) {
            throw new IllegalStateException("Kafka did not acknowledge the order", ex);
          }
        });
        if (!Boolean.TRUE.equals(sent)) return;
      } catch (Exception ex) {
        // The DB transaction rolls back. The same outbox row is retried after recovery.
        Throwable root = ex;
        while (root.getCause() != null) root = root.getCause();
        log.warn("OUTBOX_RETRY event remains in PostgreSQL: {}: {}",
          root.getClass().getSimpleName(), root.getMessage());
        return;
      }
    }
  }
}

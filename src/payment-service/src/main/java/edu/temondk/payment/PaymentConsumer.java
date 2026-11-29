package edu.temondk.payment;

import edu.temondk.events.OrderCreatedEvent;
import org.apache.kafka.clients.consumer.ConsumerRecord;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.kafka.annotation.KafkaListener;
import org.springframework.kafka.support.Acknowledgment;
import org.springframework.stereotype.Component;

@Component
public class PaymentConsumer {
  private static final Logger log = LoggerFactory.getLogger(PaymentConsumer.class);
  private final JdbcTemplate db;

  public PaymentConsumer(JdbcTemplate db) { this.db = db; }

  @KafkaListener(topics = "order-created", groupId = "payment-group")
  public void accept(ConsumerRecord<String, OrderCreatedEvent> record, Acknowledgment acknowledgment) {
    OrderCreatedEvent event = record.value();
    // A local ledger, not a call to a real bank. The primary key makes replay harmless.
    int inserted = db.update("insert into payment_records(order_id,amount_cents,currency) " +
        "values (?::uuid,?,?) on conflict (order_id) do nothing",
      event.getOrderId(), event.getAmountCents(), event.getCurrency());
    if (inserted == 1) {
      log.info("PAYMENT_RECORDED orderId={} amountCents={} offset={}",
        event.getOrderId(), event.getAmountCents(), record.offset());
    } else {
      log.info("REPLAY_SKIP orderId={} already processed offset={}", event.getOrderId(), record.offset());
    }
    // The PostgreSQL write has committed before the offset is acknowledged.
    acknowledgment.acknowledge();
  }
}

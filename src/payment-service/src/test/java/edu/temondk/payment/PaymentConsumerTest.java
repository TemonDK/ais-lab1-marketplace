package edu.temondk.payment;

import edu.temondk.events.OrderCreatedEvent;
import org.apache.kafka.clients.consumer.ConsumerRecord;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.kafka.support.Acknowledgment;

import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

class PaymentConsumerTest {
  private ConsumerRecord<String, OrderCreatedEvent> event() {
    OrderCreatedEvent e = new OrderCreatedEvent();
    e.setOrderId("fd1c6941-a14d-4bcd-a5f5-b5cd1de6e0ab");
    e.setAmountCents(12550L);
    e.setCurrency("RUB");
    return new ConsumerRecord<>("order-created", 0, 4, e.getOrderId(), e);
  }

  @Test void aFailedDatabaseWriteMustNotCommitTheKafkaOffset() {
    JdbcTemplate db = mock(JdbcTemplate.class);
    Acknowledgment ack = mock(Acknowledgment.class);
    when(db.update(any(String.class), any(Object.class), any(Object.class), any(Object.class)))
      .thenThrow(new IllegalStateException("PostgreSQL is down"));

    assertThrows(IllegalStateException.class, () -> new PaymentConsumer(db).accept(event(), ack));
    verifyNoInteractions(ack);
  }

  @Test void replayOfAnExistingOrderAcknowledgesWithoutCreatingAnotherRecord() {
    JdbcTemplate db = mock(JdbcTemplate.class);
    Acknowledgment ack = mock(Acknowledgment.class);
    when(db.update(any(String.class), any(Object.class), any(Object.class), any(Object.class)))
      .thenReturn(0); // ON CONFLICT DO NOTHING: the DB already has this orderId.

    new PaymentConsumer(db).accept(event(), ack);

    verify(ack).acknowledge();
    verify(db, times(1)).update(any(String.class), any(Object.class), any(Object.class), any(Object.class));
  }
}

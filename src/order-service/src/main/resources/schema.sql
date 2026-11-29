CREATE TABLE IF NOT EXISTS orders (
  order_id uuid PRIMARY KEY,
  buyer_id varchar(40) NOT NULL,
  amount_cents bigint NOT NULL CHECK (amount_cents > 0),
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS order_outbox (
  id bigserial PRIMARY KEY,
  order_id uuid NOT NULL UNIQUE REFERENCES orders(order_id),
  buyer_id varchar(40) NOT NULL,
  amount_cents bigint NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  sent_at timestamptz
);
CREATE INDEX IF NOT EXISTS order_outbox_pending ON order_outbox (id) WHERE sent_at IS NULL;

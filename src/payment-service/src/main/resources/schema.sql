CREATE TABLE IF NOT EXISTS payment_records (
  order_id uuid PRIMARY KEY,
  amount_cents bigint NOT NULL CHECK (amount_cents > 0),
  currency varchar(3) NOT NULL,
  processed_at timestamptz NOT NULL DEFAULT now()
);

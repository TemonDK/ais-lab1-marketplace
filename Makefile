.PHONY: build-docs lint

build-docs:
	bash ./scripts/build-docs.sh

lint:
	bash ./scripts/lint.sh

.PHONY: up down test-api rate-limit pact
up:
	docker compose up -d --build

down:
	docker compose down

test-api:
	bash tests/test-api.sh

rate-limit:
	bash tests/rate-limit-demo.sh

pact:
	mvn -B -pl src/cart-service test
	mvn -B -pl src/catalog-service test

.PHONY: deploy verify-cluster load chaos replay logs payment-logs
deploy:
	bash scripts/lab4/deploy.sh

verify-cluster:
	bash scripts/lab3/verify-cluster.sh 3

load:
	bash tests/load/generate-orders.sh

chaos:
	bash scripts/lab3/chaos-replay.sh

replay:
	bash scripts/lab3/replay.sh

logs:
	docker compose logs --no-color --follow order-service payment-service

payment-logs:
	bash scripts/lab4/logs.sh

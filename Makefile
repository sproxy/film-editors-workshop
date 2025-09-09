up:
	docker compose up -d --build

down:
	docker compose down

rebuild:
	docker compose up -d --build --force-recreate

samples:
	./samples/gen_sample.sh

smoke:
	./scripts/smoke_test.sh

whisper:
	docker compose up -d whisper

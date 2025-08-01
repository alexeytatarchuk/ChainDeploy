.PHONY: install test lint security backend-test contracts-test frontend-build compose-up compose-down

install:
	cd backend && pip install -r requirements.txt
	cd frontend && npm install
	cd contracts && npm install

test: backend-test contracts-test

backend-test:
	cd backend && pytest

contracts-test:
	cd contracts && npm test

frontend-build:
	cd frontend && npm install && npm run build

lint:
	cd backend && ruff check app tests && mypy app
	cd frontend && npm install && npm run lint
	cd contracts && npm install && npm run lint

security:
	cd backend && bandit -r app
	trivy fs .

compose-up:
	docker compose -f infra/docker-compose.yml up --build

compose-down:
	docker compose -f infra/docker-compose.yml down -v

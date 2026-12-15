COMPOSE = sudo docker compose --env-file infra/env/.env -f infra/docker/compose.dev.yml
COMPOSE_PROD = sudo docker compose --env-file infra/env/.env -f infra/docker/compose.prod.yml

BACKEND_WD = -w /app/backend


## -------------------------
## Docker lifecycle
## -------------------------

all: build

up: ## Start containers in detached mode
	$(COMPOSE) up -d --remove-orphans

## Build images and start containers
build: prisma-generate
	$(COMPOSE) up --build -d --remove-orphans

setup: ## Build the project and apply pending database migrations
	$(MAKE) build
	$(MAKE) prisma-deploy

down: ## Stop and remove containers
	$(COMPOSE) down

re: ## Restart running containers
	$(COMPOSE) restart

ps: ## Show running containers
	$(COMPOSE) ps

clean: ## Stop containers and prune Docker images/build cache
	$(COMPOSE) down --remove-orphans
	docker image prune -f
	docker builder prune -f

## -------------------------
## Monitoring
## -------------------------

alerts-up: ## Start Telegram alert notifications
	$(COMPOSE) --profile alerts up -d alertmanager

alerts-down: ## Stop Telegram alert notifications
	$(COMPOSE) --profile alerts stop alertmanager

alerts-status: ## Show Telegram alerts service status
	$(COMPOSE) --profile alerts ps alertmanager

## -------------------------
## Logs
## -------------------------

logs: ## Follow logs from all services
	$(COMPOSE) logs -f

logs-backend: ## Follow backend logs
	$(COMPOSE) logs -f backend

logs-frontend: ## Follow frontend logs
	$(COMPOSE) logs -f frontend

logs-nginx: ## Follow nginx logs
	$(COMPOSE) logs -f nginx

logs-postgres: ## Follow postgres logs
	$(COMPOSE) logs -f postgres

## -------------------------
## Shell access
## -------------------------

backend-shell: ## Open shell inside backend container
	$(COMPOSE) exec backend sh

frontend-shell: ## Open shell inside frontend container
	$(COMPOSE) exec frontend sh

db-shell: ## Open psql shell inside postgres container
	$(COMPOSE) exec postgres psql -U transcendence -d transcendence

## -------------------------
## Dependencies
## -------------------------

deps: ## Install dependencies in backend and frontend containers
	$(COMPOSE) exec backend sh -c "CI=true pnpm install"
	$(COMPOSE) exec frontend sh -c "CI=true pnpm install"

deps-backend: ## Install backend dependencies
	$(COMPOSE) exec backend sh -c "CI=true pnpm install"

deps-frontend: ## Install frontend dependencies
	$(COMPOSE) exec frontend sh -c "CI=true pnpm install"

## -------------------------
## Prisma / Database
## -------------------------

prisma-format: ## Format Prisma schema
	$(COMPOSE) exec $(BACKEND_WD) backend pnpm prisma format

prisma-validate: ## Validate Prisma schema
	$(COMPOSE) exec $(BACKEND_WD) backend pnpm prisma validate

prisma-generate: ## Generate Prisma client
	@npx pnpm i
	@if [ ! -d backend/src/generated ]; then \
		echo "backend/src/generated not found, generating Prisma client..."; \
		cd backend && npm run prisma:generate; \
	fi

prisma-migrate: ## Create and apply a new Prisma migration.
	$(COMPOSE) exec $(BACKEND_WD) backend pnpm prisma migrate dev

prisma-deploy: ## Apply pending Prisma migrations
	$(COMPOSE) exec $(BACKEND_WD) backend pnpm prisma migrate deploy

prisma-reset: ## Reset database and apply migrations from scratch
	$(COMPOSE) exec $(BACKEND_WD) backend pnpm prisma migrate reset --force

seed: ## Seed the database
	$(COMPOSE) exec $(BACKEND_WD) backend pnpm run seed

postgres:
	$(COMPOSE) up -d postgres


## -------------------------
## Tests
## -------------------------

test-backend: ## Run backend tests
	$(COMPOSE) exec $(BACKEND_WD) backend pnpm test

test-orm: ## Run backend ORM tests
	$(COMPOSE) exec $(BACKEND_WD) backend pnpm test:orm

## -------------------------
## Game tests
## -------------------------

test-attack: ## Run Attack card tests
	pnpm --filter @exploding-cats/game-core exec vitest run tests/attack.test.ts --reporter=verbose

## -------------------------
## Formatting
## -------------------------

format-check: format-check-frontend format-check-backend ## Check formatting for frontend and backend

format-fix: format-fix-frontend format-fix-backend ## Fix formatting for frontend and backend

format-check-frontend: ## Check frontend formatting
	$(COMPOSE) exec frontend sh -c "CI=true pnpm run format:check"

format-fix-frontend: ## Fix frontend formatting
	$(COMPOSE) exec frontend sh -c "CI=true pnpm run format:fix"

format-check-backend: ## Check backend formatting
	$(COMPOSE) exec backend sh -c "CI=true pnpm run format:check"

format-fix-backend: ## Fix backend formatting
	$(COMPOSE) exec backend sh -c "CI=true pnpm run format:fix"

## -------------------------
## Linting
## -------------------------

lint-check: lint-check-frontend lint-check-backend ## Check linting for frontend and backend

lint-fix: lint-fix-frontend lint-fix-backend ## Fix linting for frontend and backend

lint-check-frontend: ## Check frontend linting
	$(COMPOSE) exec frontend sh -c "CI=true pnpm run lint:check"

lint-fix-frontend: ## Fix frontend linting
	$(COMPOSE) exec frontend sh -c "CI=true pnpm run lint:fix"

lint-check-backend: ## Check backend linting
	$(COMPOSE) exec backend sh -c "CI=true pnpm run lint:check"

lint-fix-backend: ## Fix backend linting
	$(COMPOSE) exec backend sh -c "CI=true pnpm run lint:fix"

## -------------------------
## Type checking
## -------------------------

typecheck: typecheck-frontend typecheck-backend ## Run TypeScript typecheck for frontend and backend

typecheck-frontend: ## Run frontend TypeScript typecheck
	$(COMPOSE) exec frontend sh -c "CI=true pnpm run typecheck"

typecheck-backend: ## Run backend TypeScript typecheck
	$(COMPOSE) exec backend sh -c "CI=true pnpm run typecheck"

## -------------------------
## Code quality
## -------------------------

code-quality-check: format-check lint-check typecheck ## Run format check, lint check, and typecheck

code-quality-fix: format-fix lint-fix ## Run format fix and lint fix

volumes: ## Show project Docker volumes with mountpoint and size
	@echo ""
	@echo "Project Docker volumes:"
	@echo ""
	@docker volume ls --format '{{.Name}}' | grep 'ft_transcendence' | while read volume; do \
		echo "Name: $$volume"; \
		echo "Driver: $$(docker volume inspect $$volume --format '{{.Driver}}')"; \
		echo "Mountpoint: $$(docker volume inspect $$volume --format '{{.Mountpoint}}')"; \
		echo "Size: $$(docker run --rm -v $$volume:/volume alpine:latest sh -c 'du -sh /volume 2>/dev/null | cut -f1')"; \
		echo ""; \
	done

## -------------------------
## Help
## -------------------------

help: ## Show available make commands
	@echo ""
	@echo "Usage:"
	@echo "  make <command>"
	@echo ""
	@echo "Examples:"
	@echo "  make build"
	@echo "  make logs-backend"
	@echo "  make prisma-migrate name=init"
	@echo "  make code-quality-check"
	@echo ""
	@echo "Available commands:"
	@awk 'BEGIN {FS = ":.*##"; category=""} \
		/^## / { \
			if ($$0 ~ /^## -/) next; \
			category=substr($$0, 4); \
			printf "\n\033[1m%s\033[0m\n", category; \
		} \
		/^[a-zA-Z0-9_-]+:.*##/ { \
			printf "  \033[36m%-24s\033[0m %s\n", $$1, $$2; \
		}' $(MAKEFILE_LIST)
	@echo ""

## -------------------------
## Production lifecycle
## -------------------------

prod: ## Build and launch the entire production stack
	$(COMPOSE_PROD) up --build -d --remove-orphans

prod-build: ## Build all production images
	$(COMPOSE_PROD) build

prod-up: ## Start production containers
	$(COMPOSE_PROD) up -d --remove-orphans

prod-down: ## Stop production containers
	$(COMPOSE_PROD) down

prod-ps: ## Show production containers
	$(COMPOSE_PROD) ps

prod-logs: ## Follow production logs
	$(COMPOSE_PROD) logs -f

## -------------------------------------

.PHONY: help all up build setup down re ps clean \
logs logs-backend logs-frontend logs-nginx logs-postgres \
backend-shell frontend-shell db-shell \
deps deps-backend deps-frontend \
prisma-format prisma-validate prisma-generate prisma-migrate prisma-deploy prisma-reset seed \
test-backend test-orm test-attack \
format-check format-fix format-check-frontend format-fix-frontend format-check-backend format-fix-backend \
lint-check lint-fix lint-check-frontend lint-fix-frontend lint-check-backend lint-fix-backend \
typecheck typecheck-frontend typecheck-backend \
code-quality-check code-quality-fix volumes alerts-up alerts-down alerts-status \
prod prod-build prod-up prod-down prod-ps prod-logs

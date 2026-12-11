POETRY ?= poetry
DOCKER ?= docker
OSV_SCANNER ?= osv-scanner
BANDIT ?= $(POETRY) run bandit
IMAGE ?= hatamiarash7/iranleague-exporter
IMAGE_TAG ?= local

.DEFAULT_GOAL := help

##@ General

.PHONY: help
help: ## Show this help
	@awk 'BEGIN {FS = ":.*##"; printf "Usage: make \033[36m<target>\033[0m\n"} \
		/^[a-zA-Z0-9_-]+:.*##/ { printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2 } \
		/^##@/ { printf "\n\033[1m%s\033[0m\n", substr($$0, 5) }' $(MAKEFILE_LIST)

##@ Development

.PHONY: env
env: ## Open a virtual environment shell (requires poetry-plugin-shell)
	@echo "\033[0;36m\n\n!! The 'exit' should be used to properly exit the shell and the virtual environment instead of 'deactivate'. !!\n\n\033[0m"
	$(POETRY) shell

.PHONY: install
install: ## Install development and test dependencies
	$(POETRY) install --with=dev,test

.PHONY: lock
lock: ## Update poetry.lock
	$(POETRY) lock

.PHONY: run
run: ## Start the exporter with development credentials and DEBUG logging
	AUTH_USERNAME=admin AUTH_PASSWORD=1234 LOG_LEVEL=DEBUG $(POETRY) run start

##@ Quality

.PHONY: typecheck
typecheck: ## Check types with mypy
	$(POETRY) run mypy iranleague_exporter

.PHONY: lint
lint: ## Lint code with Ruff and Pylint
	$(POETRY) run ruff check iranleague_exporter tests
	$(POETRY) run pylint iranleague_exporter

.PHONY: format
format: ## Format code and apply Ruff lint fixes
	$(POETRY) run ruff format iranleague_exporter tests
	$(POETRY) run ruff check --fix iranleague_exporter tests

.PHONY: format-check
format-check: ## Check formatting without changing files
	$(POETRY) run ruff format --check iranleague_exporter tests

.PHONY: test
test: ## Run tests
	$(POETRY) run pytest -v

.PHONY: test-cov
test-cov: ## Run tests with terminal and HTML coverage reports
	$(POETRY) run pytest --cov-report html:htmlcov --cov-report term --cov=iranleague_exporter

.PHONY: check
check: typecheck lint test ## Check types, lint, and run tests

.PHONY: vuln
vuln: ## Check for vulnerabilities
	$(OSV_SCANNER) scan --lockfile poetry.lock
	$(BANDIT) -r . --severity-level=high --exclude ./.venv,./.git

##@ Docker

.PHONY: docker-build
docker-build: ## Build the local container image without pushing
	$(DOCKER) build -t $(IMAGE):$(IMAGE_TAG) .

##@ Cleanup

.PHONY: clean
clean: ## Remove test reports, tool caches, and source/test bytecode
	rm -rf htmlcov .coverage .pytest_cache .mypy_cache .ruff_cache
	find iranleague_exporter tests -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null || true
	find iranleague_exporter tests -type f -name "*.pyc" -delete 2>/dev/null || true

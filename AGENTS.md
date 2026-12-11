# Repository guidance

## Commands

- Use Python 3.13+ and Poetry; `make install` installs both `dev` and `test` groups into the repo-local `.venv`.
- `make run` starts the exporter with development credentials `admin` / `1234` and DEBUG logging. Direct `poetry run start` requires `AUTH_USERNAME` and `AUTH_PASSWORD` in the environment.
- Verify with `make lint` (Ruff, then Pylint), `make typecheck` (mypy on the package), and `make test` (pytest). The release workflow only builds/publishes/scans Docker images; it does not run these checks.
- Focused test: `poetry run pytest -q tests/test_crawler.py::TestParseDatetime::test_valid_date_time`; use a file path alone to run that module.
- `make format` runs Ruff formatting **and autofixes**. Black and isort are dependencies, but are not the Makefile's formatters.
- After dependency changes, regenerate `poetry.lock` with `make lock` rather than editing it by hand.

## Runtime details

- Both the Poetry `start` command and `python -m iranleague_exporter` call `iranleague_exporter/main.py:start`. FastAPI's lifespan starts `periodic_update()`, which immediately calls the synchronous crawler before waiting for the next update.
- `/metrics` serves the private registry in `main.py`; it does not fetch matches per request. Successful updates replace match samples; failed scrapes retain the previous match samples/count while marking scrape failure. `/ready` reflects the latest update's success, not whether any earlier update succeeded.
- `config.py` loads directly from process environment and caches `AppConfig` lazily through `get_config()`; there is no `.env` loader. `UPDATE_INTERVAL` is in **minutes**, converted through `update_interval_seconds`.
- `crawler.py` converts Jalali dates with `jdatetime`, then uses a naive datetime's `.timestamp()` (process-local timezone, not necessarily UTC). Missing times become midnight. “Future” matches are selected by a `-` score, not by comparing timestamps with now.

## Test isolation

- Tests use pytest to run `unittest.TestCase` classes. Crawler tests mock `iranleague_exporter.crawler.requests.Session`; metric-update tests patch `iranleague_exporter.main.get_matches`. Keep tests independent of the live schedule website.
- When changing environment variables in tests, call `config.reset_config()` before reading config and during cleanup; environment patching alone does not invalidate the singleton.
- `main.py` creates its registry, gauges, health state, and shutdown event at import time. `reset_config()` does not reset them; isolate any state your new tests depend on.
- Existing `tests/test_main.py` clients are not context-managed and do not run lifespan. For startup/shutdown coverage, use `with TestClient(app)` and mock the initial crawler call before entering the context.

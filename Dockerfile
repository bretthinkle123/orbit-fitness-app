# Orbit API image: plain uvicorn, no Lambda adapter (that is A2's concern).
#
# The image bakes in NO secret, emulator host or AWS endpoint. Its default behaviour is real
# Firebase verification and real AWS endpoints; only docker-compose supplies local overrides.
#
# Both stages use the same multi-arch INDEX digest: python:3.12.16-slim-bookworm, pushed
# 2026-12-19T11:55Z (docker-library/repo-info history, checked 2026-12-24). OWNER EXCEPTION to
# the 14-day cooldown (decided 2026-12-24): this digest is the only one that clears the fixable
# glibc/zstd/PAM/shadow/util-linux/zlib HIGH CVEs; it would otherwise be eligible 2027-01-02.
# The newest digest past the cooldown at the time was 44cf1793… (2026-11-24).
# Bump the digest, never ignore a fixable CVE.

FROM python:3.12-slim-bookworm@sha256:632b142d1919e68b62ff253ce73cec78dc0ea7ae7809f096f50e36311ac3d0b2 AS builder

# Same Poetry pin as CI, so the lock is resolved identically in both places.
ENV POETRY_VIRTUALENVS_IN_PROJECT=true \
    PIP_DISABLE_PIP_VERSION_CHECK=1
WORKDIR /app
RUN pip install --no-cache-dir poetry==2.4.1

# Dependencies first: this layer is rebuilt only when pyproject.toml or poetry.lock change.
COPY pyproject.toml poetry.lock ./
RUN poetry check --lock \
    && poetry install --only main --no-root --no-interaction

COPY src/ ./src/
RUN poetry install --only main --no-interaction \
    # The runtime never installs packages. pip bundles its own (older) urllib3/msgpack, which
    # scanners report as vulnerable copies of libraries the app does not use, and removing
    # pip also takes the package installer out of an attacker's hands.
    && /app/.venv/bin/python -m pip uninstall --yes pip


FROM python:3.12-slim-bookworm@sha256:632b142d1919e68b62ff253ce73cec78dc0ea7ae7809f096f50e36311ac3d0b2 AS runtime

# Fixed uid/gid so file ownership is predictable and the user is never root.
RUN groupadd --gid 10001 orbit \
    && useradd --uid 10001 --gid 10001 --no-create-home --shell /usr/sbin/nologin orbit \
    # Same reasoning as the builder: no package installer (and no bundled copies of
    # libraries it vendors) in the runtime image. Runs on the system interpreter.
    && python -m pip uninstall --yes pip setuptools wheel

WORKDIR /app
# The venv must live at the same path as in the builder: its scripts embed that path.
COPY --from=builder --chown=10001:10001 /app/.venv /app/.venv
COPY --chown=10001:10001 src/ /app/src/
COPY --chown=10001:10001 migrations/ /app/migrations/
COPY --chown=10001:10001 alembic.ini /app/alembic.ini

ENV PATH=/app/.venv/bin:$PATH \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

USER 10001:10001
EXPOSE 8000

# stdlib probe: slim images have no curl and adding one widens the attack surface.
HEALTHCHECK --interval=10s --timeout=3s --start-period=10s --retries=3 \
    CMD ["python", "-c", "import sys,urllib.request; sys.exit(0 if urllib.request.urlopen('http://127.0.0.1:8000/health',timeout=2).status==200 else 1)"]

CMD ["uvicorn", "orbit.main:app", "--host", "0.0.0.0", "--port", "8000"]

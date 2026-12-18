# ---------- Builder stage ----------
FROM python:3.14.11-slim AS builder

# uv, pinned by version and digest
COPY --from=ghcr.io/astral-sh/uv:0.13.16@sha256:492bbd8e3e2c99944a4c1d7b27710e89394d969552b744997797029223094c09 /uv /bin/uv

# Install the locked dependencies (uv.lock) into a virtual environment, using
# the image's Python. --frozen fails the build if the lock file is not used
# as is.
ENV UV_PROJECT_ENVIRONMENT=/venv \
    UV_PYTHON_DOWNLOADS=never \
    UV_LINK_MODE=copy \
    UV_COMPILE_BYTECODE=1
WORKDIR /build
COPY pyproject.toml uv.lock ./
RUN uv sync --frozen --no-dev --no-install-project

# ---------- Final stage ----------
FROM python:3.14.11-slim AS final
COPY --from=builder /venv /venv

ENV PATH="/venv/bin:$PATH" \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    HOST=0.0.0.0 \
    PORT=8000

# Create appuser to run the backend
RUN useradd --no-create-home --shell /usr/sbin/nologin --uid 1000 appuser

# Copy application files
RUN mkdir -p /backend/app /frontend /contents
COPY --chown=appuser:appuser VERSION LICENSE /backend/
COPY --chown=appuser:appuser app/*.py /backend/app/

# These files won't be part of the image in the future and will be mounted
COPY --chown=appuser:appuser app/static /frontend/static
COPY --chown=appuser:appuser app/templates /frontend/templates
COPY --chown=appuser:appuser app/locales /frontend/locales

# Backend and frontend read-only; contents read-write
RUN chmod -R 555 /backend /frontend && \
    chmod -R 755 /contents

# Switch user & working directory
USER appuser
WORKDIR /backend

VOLUME /contents
EXPOSE ${PORT}

# ---------- Entrypoint ----------
CMD WORKERS=${WORKERS:-$((2 * $(nproc) + 1))} && \
    echo "Starting Gunicorn with ${WORKERS} workers" && \
    WEBSITE_BACKEND_DIR="${WEBSITE_BACKEND_DIR:-/backend}" \
    WEBSITE_FRONTEND_DIR="${WEBSITE_FRONTEND_DIR:-/frontend}" \
    WEBSITE_CONTENTS_DIR="${WEBSITE_CONTENTS_DIR:-/contents}" \
    exec gunicorn app.main:app \
        --workers ${WORKERS} \
        --worker-class uvicorn.workers.UvicornWorker \
        --bind ${HOST}:${PORT} \
        --access-logfile - \
        --error-logfile -

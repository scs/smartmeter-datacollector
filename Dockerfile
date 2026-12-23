# syntax=docker/dockerfile:1

####################
# Builder
####################
# The wheel is pure Python, so the builder always runs natively (no QEMU emulation).
FROM --platform=$BUILDPLATFORM python:3.13-alpine AS builder

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

WORKDIR /app

RUN --mount=type=cache,target=/root/.cache/pip \
    pip3 install poetry~=2.1 poetry-plugin-export

# Locked, hashed runtime dependencies; only invalidated by changes to the lock file.
COPY pyproject.toml poetry.lock README.md ./
RUN poetry export --only main --no-ansi --output requirements.txt

COPY smartmeter_datacollector ./smartmeter_datacollector

# Build wheel
RUN poetry build --format=wheel --no-ansi --output="./dist"

####################
# Runtime
####################
FROM python:3.13-alpine AS runtime

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

WORKDIR /app

RUN apk add --no-cache tzdata

# Dependencies first, so source changes don't reinstall them
COPY --from=builder /app/requirements.txt /tmp/requirements.txt
RUN --mount=type=cache,target=/root/.cache/pip \
    pip3 install --require-hashes -r /tmp/requirements.txt

COPY --from=builder /app/dist/*.whl /tmp/
RUN pip3 install --no-cache-dir --no-deps /tmp/*.whl \
    && rm /tmp/*.whl /tmp/requirements.txt

# Create default config file
RUN mkdir /data && smartmeter-datacollector -s -c /data/datacollector.ini

VOLUME [ "/data" ]

CMD ["smartmeter-datacollector", "-c", "/data/datacollector.ini"]

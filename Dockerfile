# Stage 1: Build virtual environment on Alpine
FROM python:3.12-alpine AS builder
WORKDIR /app
RUN apk add --no-cache gcc musl-dev libpq-dev zlib-dev jpeg-dev && \
    python -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"
COPY requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt && \
    rm -rf /opt/venv/lib/python3.12/site-packages/pip* \
           /opt/venv/lib/python3.12/site-packages/setuptools* \
           /opt/venv/lib/python3.12/site-packages/wheel* && \
    find /opt/venv -type d -name "__pycache__" -exec rm -rf {} + && \
    find /opt/venv -name "*.pyc" -delete

# Stage 2: Minimal Alpine runtime
FROM python:3.12-alpine AS runner
WORKDIR /app
ENV PATH="/opt/venv/bin:$PATH" \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

RUN apk add --no-cache libpq libjpeg-turbo zlib && \
    addgroup -S appgroup && adduser -S appuser -G appgroup
COPY --from=builder /opt/venv /opt/venv
COPY app ./app
COPY run.py ./
RUN mkdir -p /app/storage && chown -R appuser:appgroup /app/storage

USER appuser
EXPOSE 3004
CMD ["python", "run.py"]

MAINTAINER test-error

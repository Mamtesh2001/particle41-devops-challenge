# Stage 1: Builder
FROM python:3.12-alpine AS builder
WORKDIR /app
COPY app.py .
RUN apk add --no-cache py3-pip && \
    pip install --no-cache-dir flask && \
    adduser -D appuser

# Stage 2: Runtime
FROM python:3.12-alpine
WORKDIR /app
COPY --from=builder /app/app.py .
COPY --from=builder /usr/local/lib/python3.12/site-packages /usr/local/lib/python3.12/site-packages
COPY --from=builder /etc/passwd /etc/passwd
USER appuser
EXPOSE 8080
CMD ["python", "app.py"]
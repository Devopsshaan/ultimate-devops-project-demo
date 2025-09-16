# -------- base image --------
FROM ruby:3.3-slim AS base

# -------- builder --------
FROM base AS builder
WORKDIR /app

# System deps (needed for native gems like pg, nokogiri, etc.)
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential git curl ca-certificates && \
    rm -rf /var/lib/apt/lists/*

# Copy Gemfile & install gems (cached layer)
COPY Gemfile Gemfile.lock ./
RUN bundle install --jobs=4 --retry=3

# -------- runtime --------
FROM base AS release
WORKDIR /email_server

# Create non-root user for security
RUN useradd -m -u 10001 appuser

# Copy installed gems from builder
COPY --from=builder /usr/local/bundle /usr/local/bundle/

# Copy app source code
COPY . .

# ✅ Fix permissions so appuser can read/write
RUN chown -R appuser:appuser /email_server

# Switch to non-root user
USER appuser

# Expose service port (default 8080)
ENV EMAIL_PORT=8080
EXPOSE ${EMAIL_PORT}

# Add healthcheck (calls /health endpoint)
HEALTHCHECK --interval=30s --timeout=3s --retries=3 \
  CMD curl -fsS http://localhost:${EMAIL_PORT}/health || exit 1

# Start the service
CMD ["bundle", "exec", "ruby", "email_server.rb"]

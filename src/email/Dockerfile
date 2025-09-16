# -------- base image --------
FROM ruby:3.2.2-slim AS base

# -------- builder --------
FROM base AS builder
WORKDIR /app

# Copy dependency files first for caching
COPY Gemfile Gemfile.lock ./

# Install system dependencies + Ruby gems
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential git curl ca-certificates && \
    rm -rf /var/lib/apt/lists/* && \
    bundle install

# -------- runtime --------
FROM base AS release
WORKDIR /email_server

# Copy app source code
COPY . .

# Copy installed gems from builder
COPY --from=builder /usr/local/bundle/ /usr/local/bundle/

# Default port (can override with -e EMAIL_PORT=xxxx)
ENV EMAIL_PORT=8080
EXPOSE ${EMAIL_PORT}

# Add a simple healthcheck
HEALTHCHECK --interval=30s --timeout=3s --retries=3 \
  CMD curl -fsS http://localhost:${EMAIL_PORT}/health || exit 1

# Run app
ENTRYPOINT ["bundle", "exec", "ruby", "email_server.rb"]

FROM nats:2.10-alpine

# Install additional tools for health checks and monitoring
RUN apk add --no-cache curl jq

# Create non-root user
RUN addgroup -g 1001 nats && \
    adduser -D -u 1001 -G nats nats

# Create necessary directories
RUN mkdir -p /logs /data /config /certs /creds && \
    chown -R nats:nats /logs /data /config

# Copy configuration
COPY nats-hub-simple.conf /config/nats-hub.conf
RUN chown nats:nats /config/nats-hub.conf

# Switch to non-root user
USER nats

# Health check
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD nats server check --server=nats://localhost:4222 || exit 1

# Expose ports
EXPOSE 4222 8222 7422

# Start NATS server
CMD ["nats-server", "--config", "/config/nats-hub.conf"]

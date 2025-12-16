FROM nats:2.10-alpine

# Install additional tools
RUN apk add --no-cache curl jq envsubst

# Create non-root user
RUN addgroup -g 1001 nats && \
    adduser -D -u 1001 -G nats nats

# Create necessary directories
RUN mkdir -p /logs /data /config /certs /creds && \
    chown -R nats:nats /logs /data /config

# Copy configuration template
COPY nats-leaf.conf /config/nats-leaf.conf.template
RUN chown nats:nats /config/nats-leaf.conf.template

# Create startup script to substitute environment variables
RUN echo '#!/bin/sh' > /config/start.sh && \
    echo 'envsubst < /config/nats-leaf.conf.template > /config/nats-leaf.conf' >> /config/start.sh && \
    echo 'exec nats-server --config /config/nats-leaf.conf' >> /config/start.sh && \
    chmod +x /config/start.sh && \
    chown nats:nats /config/start.sh

# Switch to non-root user
USER nats

# Health check
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD nats server check --server=nats://localhost:4222 || exit 1

# Expose ports
EXPOSE 4222 8222

# Start with environment substitution
CMD ["/config/start.sh"]

FROM nats:2.10-alpine

# Create directories
RUN mkdir -p /etc/nats/certs /etc/nats/auth

# Copy configuration
COPY nats-hub.conf /etc/nats/nats-server.conf

# Set permissions
RUN chmod 644 /etc/nats/nats-server.conf

# Expose ports
EXPOSE 4222 8222 7422

# Health check
HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 \
  CMD nats-server --signal=status || exit 1

CMD ["nats-server", "-c", "/etc/nats/nats-server.conf"]

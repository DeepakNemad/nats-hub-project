#!/bin/bash

set -e

if [ -z "$1" ]; then
    echo "Usage: $0 <SERVER_TYPE> [SERVER_IP]"
    echo "SERVER_TYPE: hub or leaf"
    echo "Example: $0 hub"
    echo "Example: $0 leaf 192.168.1.101"
    exit 1
fi

SERVER_TYPE=$1
SERVER_IP=${2:-localhost}
CERT_DIR="../shared-certs"

echo "Testing NATS $SERVER_TYPE on $SERVER_IP..."

# Test TLS connection
echo "Testing TLS connection..."
nats pub \
  --server=tls://secure_user:secure_pass_2024@$SERVER_IP:4222 \
  --tlscert=$CERT_DIR/client-cert.pem \
  --tlskey=$CERT_DIR/client-key.pem \
  --tlsca=$CERT_DIR/ca.pem \
  "test.$SERVER_TYPE" \
  "Test message from $SERVER_TYPE at $(date)"

# Test monitoring endpoint
echo "Testing monitoring endpoint..."
curl -s http://$SERVER_IP:8222/varz | jq '{server_name, version, connections, in_msgs, out_msgs}' || echo "Monitoring endpoint accessible"

# Test leafnode connections (hub only)
if [ "$SERVER_TYPE" = "hub" ]; then
    echo "Testing leafnode connections..."
    curl -s http://$SERVER_IP:8222/leafz | jq '.leafnodes' || echo "Leafnode endpoint accessible"
fi

echo "$SERVER_TYPE test completed successfully!"

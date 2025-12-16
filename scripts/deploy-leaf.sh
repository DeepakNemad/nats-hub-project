#!/bin/bash

# Enhanced NATS Leaf Deployment Script with NSC
set -e

if [ -z "$1" ]; then
    echo "Usage: $0 <HUB_IP_ADDRESS>"
    echo "Example: $0 192.168.1.100"
    exit 1
fi

HUB_IP=$1

echo "Deploying NATS Leaf connecting to Hub: $HUB_IP"

# Check prerequisites
if ! command -v docker &> /dev/null; then
    echo "ERROR: Docker is required but not installed"
    exit 1
fi

# Check required files
if [ ! -f "../nsc-accounts.conf" ]; then
    echo "ERROR: NSC accounts configuration not found. Please copy from hub machine."
    exit 1
fi

if [ ! -f "../credentials/leaf_user.creds" ]; then
    echo "ERROR: Leaf user credentials not found. Please copy from hub machine."
    exit 1
fi

if [ ! -d "../shared-certs" ]; then
    echo "ERROR: Certificates not found. Please copy shared-certs directory from hub machine."
    exit 1
fi

# Update leaf configuration with hub IP
sed "s/HUB_IP/$HUB_IP/g" ../leaf-deployment/nats-leaf.conf > /tmp/nats-leaf.conf
cp /tmp/nats-leaf.conf ../leaf-deployment/nats-leaf.conf

# Create logs directory
mkdir -p ../leaf-deployment/logs

# Deploy leaf
cd ../leaf-deployment

echo "Building and starting NATS Leaf..."
docker compose down --remove-orphans 2>/dev/null || true
HUB_IP=$HUB_IP docker compose build --no-cache
HUB_IP=$HUB_IP docker compose up -d

# Wait for service to be ready
echo "Waiting for NATS Leaf to be ready..."
sleep 10

# Health check
for i in {1..30}; do
    if curl -sf http://localhost:8222/healthz > /dev/null 2>&1; then
        echo "NATS Leaf is healthy and ready!"
        break
    fi
    if [ $i -eq 30 ]; then
        echo "ERROR: NATS Leaf failed to start properly"
        docker compose logs
        exit 1
    fi
    sleep 2
done

# Check leafnode connection
echo "Checking leafnode connection..."
sleep 5
if curl -sf http://localhost:8222/leafz | jq -e '.leafnodes | length > 0' > /dev/null 2>&1; then
    echo "Leafnode connected to hub successfully!"
else
    echo "WARNING: Leafnode connection status unclear. Check logs if needed."
fi

echo ""
echo "NATS Leaf deployed successfully!"
echo "Monitor: http://$(hostname -I | awk '{print $1}'):8222"
echo "NATS: tls://$(hostname -I | awk '{print $1}'):4222"
echo "Connected to Hub: $HUB_IP"

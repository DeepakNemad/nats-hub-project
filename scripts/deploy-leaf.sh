#!/bin/bash

set -e

# Check if HUB_IP_ADDRESS is provided
if [ -z "$1" ]; then
    echo "Usage: $0 <HUB_IP_ADDRESS>"
    echo "Example: $0 192.168.1.100"
    exit 1
fi

HUB_IP_ADDRESS=$1

echo "Deploying NATS Leaf Node..."
echo "Hub IP Address: $HUB_IP_ADDRESS"

# Check if certificates exist
if [ ! -f "../shared-certs/ca.pem" ]; then
    echo "Error: Certificates not found. Copy certificates from hub machine to ../shared-certs/"
    exit 1
fi

# Create logs directory
mkdir -p ../leaf-deployment/logs

# Navigate to leaf deployment directory
cd ../leaf-deployment

# Set environment variable
export HUB_IP_ADDRESS=$HUB_IP_ADDRESS

# Build and deploy
echo "Building NATS Leaf container..."
docker-compose build

echo "Starting NATS Leaf..."
docker-compose up -d

# Wait for service to be ready
echo "Waiting for NATS Leaf to be ready..."
sleep 15

# Check health
if docker-compose ps | grep -q "Up (healthy)"; then
    echo "NATS Leaf deployed successfully!"
    echo "Leaf is accessible at:"
    echo "  - NATS: tls://$(hostname -I | awk '{print $1}'):4222"
    echo "  - Monitor: http://$(hostname -I | awk '{print $1}'):8222"
    echo "Connected to Hub: $HUB_IP_ADDRESS:7422"
else
    echo "NATS Leaf deployment failed. Check logs:"
    docker-compose logs
    exit 1
fi

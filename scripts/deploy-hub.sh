#!/bin/bash

set -e

echo "Deploying NATS Hub..."

# Check if certificates exist
if [ ! -f "../shared-certs/ca.pem" ]; then
    echo "Certificates not found. Generating..."
    ./generate-certs.sh
fi

# Create logs directory
mkdir -p ../hub-deployment/logs

# Navigate to hub deployment directory
cd ../hub-deployment

# Build and deploy
echo "Building NATS Hub container..."
docker-compose build

echo "Starting NATS Hub..."
docker-compose up -d

# Wait for service to be ready
echo "Waiting for NATS Hub to be ready..."
sleep 10

# Check health
if docker-compose ps | grep -q "Up (healthy)"; then
    echo "NATS Hub deployed successfully!"
    echo "Hub is accessible at:"
    echo "  - NATS: tls://$(hostname -I | awk '{print $1}'):4222"
    echo "  - Monitor: http://$(hostname -I | awk '{print $1}'):8222"
    echo "  - Leafnode: tls://$(hostname -I | awk '{print $1}'):7422"
else
    echo "NATS Hub deployment failed. Check logs:"
    docker-compose logs
    exit 1
fi

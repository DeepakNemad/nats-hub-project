#!/bin/bash

# Enhanced NATS Hub Deployment Script with NSC
set -e

echo "Deploying NATS Hub with NSC Authentication..."

# Check prerequisites
if ! command -v docker &> /dev/null; then
    echo "ERROR: Docker is required but not installed"
    exit 1
fi

if ! docker compose version &> /dev/null; then
    echo "ERROR: Docker Compose is required but not installed"
    exit 1
fi

# Check if NSC is set up
if [ ! -f "../nsc-accounts.conf" ]; then
    echo "WARNING: NSC not configured. Running setup..."
    ./setup-nsc.sh
fi

# Check certificates
if [ ! -f "../shared-certs/server-cert.pem" ]; then
    echo "WARNING: Certificates not found. Generating..."
    ./generate-certs.sh
fi

# Create logs directory
mkdir -p ../hub-deployment/logs

# Deploy hub
cd ../hub-deployment

echo "Building and starting NATS Hub..."
docker compose down --remove-orphans 2>/dev/null || true
docker compose build --no-cache
docker compose up -d

# Wait for service to be ready
echo "Waiting for NATS Hub to be ready..."
sleep 10

# Health check
for i in {1..30}; do
    if curl -sf http://localhost:8222/healthz > /dev/null 2>&1; then
        echo "NATS Hub is healthy and ready!"
        break
    fi
    if [ $i -eq 30 ]; then
        echo "ERROR: NATS Hub failed to start properly"
        docker compose logs
        exit 1
    fi
    sleep 2
done

# Display connection info
echo ""
echo "NATS Hub deployed successfully!"
echo "Monitor: http://$(hostname -I | awk '{print $1}'):8222"
echo "NATS: tls://$(hostname -I | awk '{print $1}'):4222"
echo "Leafnode: tls://$(hostname -I | awk '{print $1}'):7422"
echo ""
echo "Credentials available in: ../credentials/"
echo "Use JWT credentials for authentication"

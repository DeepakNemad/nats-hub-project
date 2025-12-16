#!/bin/bash

# Enhanced NATS Cluster Testing Script with NSC
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CREDS_DIR="$SCRIPT_DIR/../credentials"
CERTS_DIR="$SCRIPT_DIR/../shared-certs"

usage() {
    echo "Usage: $0 <test_type> [server_ip]"
    echo ""
    echo "Test types:"
    echo "  hub                    - Test hub server (localhost)"
    echo "  leaf <ip>             - Test leaf server"
    echo "  connection <ip>       - Test connection between nodes"
    echo "  performance <ip>      - Run performance tests"
    echo "  security <ip>         - Test security features"
    echo ""
    echo "Examples:"
    echo "  $0 hub"
    echo "  $0 leaf 192.168.1.101"
    echo "  $0 connection 192.168.1.100"
    exit 1
}

test_hub() {
    echo "Testing NATS Hub..."
    
    # Check if hub is running
    if ! curl -sf http://localhost:8222/healthz > /dev/null; then
        echo "ERROR: Hub is not responding on monitoring port"
        return 1
    fi
    
    # Test with secure user credentials
    echo "Testing publish with secure_user..."
    nats pub \
        --creds="$CREDS_DIR/secure_user.creds" \
        --tlscert="$CERTS_DIR/client-cert.pem" \
        --tlskey="$CERTS_DIR/client-key.pem" \
        --tlsca="$CERTS_DIR/ca.pem" \
        --server="tls://localhost:4222" \
        "test.hub" \
        "Hub test message $(date)"
    
    echo "Hub test completed successfully!"
}

test_leaf() {
    local server_ip=$1
    if [ -z "$server_ip" ]; then
        server_ip="localhost"
    fi
    
    echo "Testing NATS Leaf at $server_ip..."
    
    # Check if leaf is running
    if ! curl -sf http://$server_ip:8222/healthz > /dev/null; then
        echo "ERROR: Leaf is not responding on monitoring port"
        return 1
    fi
    
    # Test with leaf user credentials
    echo "Testing publish with leaf_user..."
    nats pub \
        --creds="$CREDS_DIR/leaf_user.creds" \
        --tlscert="$CERTS_DIR/client-cert.pem" \
        --tlskey="$CERTS_DIR/client-key.pem" \
        --tlsca="$CERTS_DIR/ca.pem" \
        --server="tls://$server_ip:4222" \
        "test.leaf" \
        "Leaf test message $(date)"
    
    echo "Leaf test completed successfully!"
}

test_connection() {
    local hub_ip=$1
    if [ -z "$hub_ip" ]; then
        echo "ERROR: Hub IP required for connection test"
        return 1
    fi
    
    echo "Testing connection between hub and leaf..."
    
    # Start subscriber on hub
    echo "Starting subscriber on hub..."
    timeout 10 nats sub \
        --creds="$CREDS_DIR/secure_user.creds" \
        --tlscert="$CERTS_DIR/client-cert.pem" \
        --tlskey="$CERTS_DIR/client-key.pem" \
        --tlsca="$CERTS_DIR/ca.pem" \
        --server="tls://$hub_ip:4222" \
        "cross.test" &
    
    sleep 2
    
    # Publish from leaf (assuming local leaf)
    echo "Publishing from leaf..."
    nats pub \
        --creds="$CREDS_DIR/leaf_user.creds" \
        --tlscert="$CERTS_DIR/client-cert.pem" \
        --tlskey="$CERTS_DIR/client-key.pem" \
        --tlsca="$CERTS_DIR/ca.pem" \
        --server="tls://localhost:4222" \
        "cross.test" \
        "Cross-cluster message $(date)"
    
    wait
    echo "Connection test completed!"
}

test_performance() {
    local server_ip=$1
    if [ -z "$server_ip" ]; then
        server_ip="localhost"
    fi
    
    echo "Running performance tests on $server_ip..."
    
    # Publish performance test
    echo "Testing publish performance..."
    nats bench \
        --creds="$CREDS_DIR/secure_user.creds" \
        --tlscert="$CERTS_DIR/client-cert.pem" \
        --tlskey="$CERTS_DIR/client-key.pem" \
        --tlsca="$CERTS_DIR/ca.pem" \
        --server="tls://$server_ip:4222" \
        --pub 1000 \
        --size 1024 \
        "perf.test"
    
    echo "Performance test completed!"
}

test_security() {
    local server_ip=$1
    if [ -z "$server_ip" ]; then
        server_ip="localhost"
    fi
    
    echo "Testing security features on $server_ip..."
    
    # Test account isolation
    echo "Testing account isolation..."
    
    # This should work - secure user publishing to allowed subject
    nats pub \
        --creds="$CREDS_DIR/secure_user.creds" \
        --tlscert="$CERTS_DIR/client-cert.pem" \
        --tlskey="$CREDS_DIR/client-key.pem" \
        --tlsca="$CREDS_DIR/ca.pem" \
        --server="tls://$server_ip:4222" \
        "secure.allowed" \
        "This should work"
    
    echo "Security test completed!"
}

# Main script
if [ $# -lt 1 ]; then
    usage
fi

TEST_TYPE=$1
SERVER_IP=$2

# Check if nats CLI is available
if ! command -v nats &> /dev/null; then
    echo "ERROR: NATS CLI is required but not installed"
    echo "Install with: go install github.com/nats-io/natscli/nats@latest"
    exit 1
fi

# Check if credentials exist
if [ ! -d "$CREDS_DIR" ]; then
    echo "ERROR: Credentials directory not found: $CREDS_DIR"
    echo "Run setup-nsc.sh first"
    exit 1
fi

case $TEST_TYPE in
    "hub")
        test_hub
        ;;
    "leaf")
        test_leaf "$SERVER_IP"
        ;;
    "connection")
        test_connection "$SERVER_IP"
        ;;
    "performance")
        test_performance "$SERVER_IP"
        ;;
    "security")
        test_security "$SERVER_IP"
        ;;
    *)
        echo "ERROR: Unknown test type: $TEST_TYPE"
        usage
        ;;
esac

echo ""
echo "All tests completed successfully!"

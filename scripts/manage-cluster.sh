#!/bin/bash

# NATS Cluster Management Script
set -e

usage() {
    echo "NATS Cluster Management Tool"
    echo ""
    echo "Usage: $0 <command> [options]"
    echo ""
    echo "Commands:"
    echo "  status [ip]           - Show cluster status"
    echo "  logs <hub|leaf>       - Show service logs"
    echo "  restart <hub|leaf>    - Restart service"
    echo "  backup                - Backup configuration and data"
    echo "  monitor [ip]          - Real-time monitoring"
    echo "  accounts              - List NSC accounts and users"
    echo "  rotate-certs          - Rotate TLS certificates"
    echo ""
    echo "Examples:"
    echo "  $0 status"
    echo "  $0 logs hub"
    echo "  $0 monitor 192.168.1.100"
    exit 1
}

show_status() {
    local server_ip=${1:-localhost}
    
    echo "NATS Cluster Status"
    echo "======================"
    
    if curl -sf http://$server_ip:8222/varz > /dev/null; then
        echo "Server: $server_ip is running"
        
        # Get basic stats
        local stats=$(curl -s http://$server_ip:8222/varz)
        echo "Connections: $(echo $stats | jq -r '.connections // 0')"
        echo "Messages In: $(echo $stats | jq -r '.in_msgs // 0')"
        echo "Messages Out: $(echo $stats | jq -r '.out_msgs // 0')"
        echo "Memory: $(echo $stats | jq -r '.mem // 0') bytes"
        
        # Check leafnode connections if hub
        local leafs=$(curl -s http://$server_ip:8222/leafz 2>/dev/null | jq -r '.leafnodes | length' 2>/dev/null || echo "0")
        if [ "$leafs" != "0" ]; then
            echo "Leaf Connections: $leafs"
        fi
    else
        echo "ERROR: Server: $server_ip is not responding"
    fi
}

show_logs() {
    local service=$1
    
    case $service in
        "hub")
            cd ../hub-deployment
            docker compose logs -f nats-hub
            ;;
        "leaf")
            cd ../leaf-deployment
            docker compose logs -f nats-leaf
            ;;
        *)
            echo "❌ Invalid service. Use 'hub' or 'leaf'"
            exit 1
            ;;
    esac
}

restart_service() {
    local service=$1
    
    case $service in
        "hub")
            echo "Restarting NATS Hub..."
            cd ../hub-deployment
            docker compose restart nats-hub
            ;;
        "leaf")
            echo "Restarting NATS Leaf..."
            cd ../leaf-deployment
            docker compose restart nats-leaf
            ;;
        *)
            echo "ERROR: Invalid service. Use 'hub' or 'leaf'"
            exit 1
            ;;
    esac
    
    echo "Service restarted successfully"
}

backup_config() {
    echo "Creating backup..."
    
    local backup_dir="backup-$(date +%Y%m%d-%H%M%S)"
    mkdir -p "../$backup_dir"
    
    # Backup configurations
    cp -r ../hub-deployment "../$backup_dir/"
    cp -r ../leaf-deployment "../$backup_dir/"
    cp -r ../shared-certs "../$backup_dir/"
    cp -r ../credentials "../$backup_dir/" 2>/dev/null || true
    cp ../nsc-accounts.conf "../$backup_dir/" 2>/dev/null || true
    
    # Backup NSC store
    if [ -d "../nsc-store" ]; then
        cp -r ../nsc-store "../$backup_dir/"
    fi
    
    echo "Backup created: $backup_dir"
}

monitor_realtime() {
    local server_ip=${1:-localhost}
    
    echo "Real-time NATS Monitoring (Press Ctrl+C to stop)"
    echo "Server: $server_ip"
    echo ""
    
    while true; do
        clear
        echo "NATS Real-time Monitor - $(date)"
        echo "================================"
        
        if curl -sf http://$server_ip:8222/varz > /dev/null; then
            local stats=$(curl -s http://$server_ip:8222/varz)
            
            echo "Server Info:"
            echo "  Name: $(echo $stats | jq -r '.server_name // "unknown"')"
            echo "  Version: $(echo $stats | jq -r '.version // "unknown"')"
            echo "  Uptime: $(echo $stats | jq -r '.uptime // "unknown"')"
            echo ""
            
            echo "Connections:"
            echo "  Active: $(echo $stats | jq -r '.connections // 0')"
            echo "  Total: $(echo $stats | jq -r '.total_connections // 0')"
            echo ""
            
            echo "Messages:"
            echo "  In: $(echo $stats | jq -r '.in_msgs // 0')"
            echo "  Out: $(echo $stats | jq -r '.out_msgs // 0')"
            echo "  Bytes In: $(echo $stats | jq -r '.in_bytes // 0')"
            echo "  Bytes Out: $(echo $stats | jq -r '.out_bytes // 0')"
            echo ""
            
            echo "Memory:"
            echo "  Used: $(echo $stats | jq -r '.mem // 0') bytes"
            echo ""
            
            # Leafnode info
            local leafs=$(curl -s http://$server_ip:8222/leafz 2>/dev/null)
            if [ $? -eq 0 ]; then
                local leaf_count=$(echo $leafs | jq -r '.leafnodes | length' 2>/dev/null || echo "0")
                echo "Leafnodes: $leaf_count connected"
            fi
        else
            echo "ERROR: Server not responding"
        fi
        
        sleep 5
    done
}

list_accounts() {
    echo "NSC Accounts and Users"
    echo "========================"
    
    if [ ! -d "../nsc-store" ]; then
        echo "ERROR: NSC store not found. Run setup-nsc.sh first."
        return 1
    fi
    
    cd ../nsc-store
    
    echo "Operator: $(nsc describe operator | grep Name | awk '{print $2}')"
    echo ""
    
    for account in $(nsc list accounts | grep -v "Accounts:" | awk '{print $1}'); do
        echo "Account: $account"
        nsc list users --account $account | grep -v "Users:" | sed 's/^/  /'
        echo ""
    done
    
    cd - > /dev/null
}

rotate_certificates() {
    echo "Rotating TLS Certificates..."
    
    # Backup current certificates
    if [ -d "../shared-certs" ]; then
        mv ../shared-certs "../shared-certs-backup-$(date +%Y%m%d-%H%M%S)"
    fi
    
    # Generate new certificates
    ./generate-certs.sh
    
    echo "Certificate rotation complete!"
    echo "Next steps:"
    echo "   1. Copy new certificates to all leaf nodes"
    echo "   2. Restart all NATS services"
    echo "   3. Update any client applications"
}

# Main script
if [ $# -lt 1 ]; then
    usage
fi

COMMAND=$1
shift

case $COMMAND in
    "status")
        show_status "$@"
        ;;
    "logs")
        show_logs "$@"
        ;;
    "restart")
        restart_service "$@"
        ;;
    "backup")
        backup_config
        ;;
    "monitor")
        monitor_realtime "$@"
        ;;
    "accounts")
        list_accounts
        ;;
    "rotate-certs")
        rotate_certificates
        ;;
    *)
        echo "ERROR: Unknown command: $COMMAND"
        usage
        ;;
esac

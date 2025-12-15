# Distributed NATS Hub and Leaf Node Cluster

Production-ready, secure NATS messaging cluster designed for distributed deployment across multiple machines with TLS encryption, account-based security, and professional-grade configuration.

## Architecture

```
Machine 1 (Hub)              Machine 2 (Leaf)           Machine N (Leaf)
┌─────────────────┐         ┌─────────────────┐         ┌─────────────────┐
│   NATS Hub      │         │   NATS Leaf     │         │   NATS Leaf     │
│   Port: 4222    │◄────────┤   Port: 4222    │         │   Port: 4222    │
│   Monitor: 8222 │         │   Monitor: 8222 │         │   Monitor: 8222 │
│   Leafnode: 7422│         │                 │         │                 │
└─────────────────┘         └─────────────────┘         └─────────────────┘
```

## Security Features

- **Mutual TLS**: All connections encrypted with certificate-based authentication
- **Account Isolation**: Separate accounts with granular permissions
- **Password Hashing**: Bcrypt-hashed passwords for all accounts
- **Certificate Authority**: Self-signed CA for internal PKI
- **Network Security**: Docker security options and read-only containers
- **Health Monitoring**: Built-in health checks and monitoring endpoints

## Directory Structure

```
NATS/
├── hub-deployment/
│   ├── Dockerfile
│   ├── docker-compose.yml
│   └── nats-hub.conf
├── leaf-deployment/
│   ├── Dockerfile
│   ├── docker-compose.yml
│   └── nats-leaf.conf
├── shared-certs/              # TLS certificates (generated)
├── scripts/
│   ├── generate-certs.sh      # Certificate generation
│   ├── deploy-hub.sh          # Hub deployment
│   ├── deploy-leaf.sh         # Leaf deployment
│   └── test-cluster.sh        # Cluster testing
└── README.md
```

## Deployment Guide

### Prerequisites

- Docker and Docker Compose installed on all machines
- Network connectivity between machines on required ports
- NATS CLI tool for testing (optional)

### Step 1: Generate Certificates

On the hub machine, generate TLS certificates:

```bash
cd scripts/
./generate-certs.sh
```

Copy the `shared-certs/` directory to all leaf machines.

### Step 2: Deploy Hub (Machine 1)

```bash
cd scripts/
./deploy-hub.sh
```

The hub will be accessible at:
- NATS: `tls://HUB_IP:4222`
- Monitor: `http://HUB_IP:8222`
- Leafnode: `tls://HUB_IP:7422`

### Step 3: Deploy Leaf Nodes (Machine 2, 3, ...)

On each leaf machine:

```bash
cd scripts/
./deploy-leaf.sh <HUB_IP_ADDRESS>
```

Example:
```bash
./deploy-leaf.sh 192.168.1.100
```

### Step 4: Test Deployment

Test hub:
```bash
cd scripts/
./test-cluster.sh hub
```

Test leaf:
```bash
cd scripts/
./test-cluster.sh leaf <LEAF_IP>
```

## Account Configuration

### SYS Account
- **User**: `sys_admin`
- **Purpose**: System monitoring and management
- **Permissions**: Full access to `$SYS.>` subjects

### SECURE_ACCOUNT
- **User**: `secure_user`
- **Purpose**: Main application account
- **Permissions**: 
  - Publish: `secure.>`, `public.>`, `app.>`
  - Subscribe: `secure.>`, `public.>`, `app.>`, `_INBOX.>`
- **Exports**: Services and streams to other accounts

### LEAF_ACCOUNT
- **User**: `leaf_user`
- **Purpose**: Leaf node operations
- **Permissions**:
  - Publish: `leaf.>`, `public.>`, `app.>`
  - Subscribe: `leaf.>`, `public.>`, `app.>`, `_INBOX.>`
- **Imports**: Services from SECURE_ACCOUNT

### LOCAL_LEAF Account (Leaf nodes only)
- **User**: `local_user`
- **Purpose**: Local leaf operations
- **Permissions**: Local and leaf-specific subjects

## Network Ports

| Service | Port | Protocol | Purpose |
|---------|------|----------|---------|
| NATS Client | 4222 | TLS | Client connections |
| HTTP Monitor | 8222 | HTTP | Monitoring and stats |
| Leafnode | 7422 | TLS | Hub-to-leaf connections |

## Security Configuration

### TLS Settings
- Certificate validity: 10 years
- Mutual TLS authentication required
- Certificate verification enabled
- Timeout: 5 seconds

### Container Security
- Non-root user execution
- Read-only filesystem
- No new privileges
- Security options enabled
- Resource limits configured

### Authentication
- Bcrypt password hashing
- Account-based isolation
- Connection timeouts
- Authorization timeouts

## Testing Commands

### Basic TLS Connection Test
```bash
nats pub \
  --server=tls://secure_user:secure_pass_2024@HUB_IP:4222 \
  --tlscert=shared-certs/client-cert.pem \
  --tlskey=shared-certs/client-key.pem \
  --tlsca=shared-certs/ca.pem \
  "test.message" \
  "Hello World"
```

### Monitor Server Status
```bash
curl -s http://HUB_IP:8222/varz | jq '{server_name, connections, in_msgs, out_msgs}'
```

### Check Leafnode Connections
```bash
curl -s http://HUB_IP:8222/leafz | jq '.leafnodes'
```

## Monitoring and Maintenance

### Health Checks
- Automatic health checks every 30 seconds
- Service restart on failure
- Status monitoring via HTTP endpoints

### Log Management
- Logs stored in `./logs/` directory
- JSON structured logging
- Timestamp inclusion

### Performance Monitoring
```bash
# Hub statistics
curl -s http://HUB_IP:8222/varz

# Leaf statistics  
curl -s http://LEAF_IP:8222/varz

# Connection details
curl -s http://HUB_IP:8222/connz
```

## Troubleshooting

### Check Container Status
```bash
docker-compose ps
docker-compose logs nats-hub
docker-compose logs nats-leaf
```

### Verify Certificates
```bash
openssl x509 -in shared-certs/server-cert.pem -text -noout
openssl verify -CAfile shared-certs/ca.pem shared-certs/server-cert.pem
```

### Test Network Connectivity
```bash
# Test port connectivity
telnet HUB_IP 4222
telnet HUB_IP 7422

# Test TLS handshake
openssl s_client -connect HUB_IP:4222 -cert shared-certs/client-cert.pem -key shared-certs/client-key.pem -CAfile shared-certs/ca.pem
```

### Common Issues

1. **Certificate Errors**: Ensure certificates are copied to all machines
2. **Network Connectivity**: Verify firewall rules and port accessibility
3. **Authentication Failures**: Check username/password combinations
4. **Leafnode Connection Issues**: Verify hub IP address in leaf configuration

## Scaling

### Adding New Leaf Nodes
1. Copy `shared-certs/` to new machine
2. Run `./deploy-leaf.sh <HUB_IP>` on new machine
3. Verify connection via monitoring endpoints

### High Availability
- Deploy multiple hub instances with clustering
- Use load balancers for client connections
- Implement backup and recovery procedures

## Production Considerations

### Security
- Use external Certificate Authority in production
- Implement certificate rotation policies
- Use secrets management for passwords
- Enable audit logging
- Configure firewall rules

### Performance
- Monitor resource usage and set limits
- Configure appropriate connection limits
- Implement message persistence if required
- Use SSD storage for better performance

### Backup and Recovery
- Regular configuration backups
- Certificate backup and rotation
- Disaster recovery procedures
- Multi-region deployment strategies

## References

- [NATS Official Documentation](https://nats.io/)
- [NATS Security Guide](https://docs.nats.io/running-a-nats-service/configuration/securing_nats)
- [Leafnodes Configuration](https://docs.nats.io/running-a-nats-service/configuration/leafnodes)
- [Docker Security Best Practices](https://docs.docker.com/engine/security/)

## Support

For issues and questions:
1. Check container logs: `docker-compose logs`
2. Verify network connectivity between machines
3. Test certificate validity and permissions
4. Review NATS server configuration files

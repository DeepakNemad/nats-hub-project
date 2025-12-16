# Professional NATS Hub and Leaf Node Cluster with NSC

Production-ready, secure NATS messaging cluster with JWT-based authentication using NATS Security Configurator (NSC), TLS encryption, and enterprise-grade configuration.

## Architecture

```
Machine 1 (Hub)              Machine 2 (Leaf)           Machine N (Leaf)
┌─────────────────┐         ┌─────────────────┐         ┌─────────────────┐
│   NATS Hub      │         │   NATS Leaf     │         │   NATS Leaf     │
│   Port: 4222    │◄────────┤   Port: 4222    │         │   Port: 4222    │
│   Monitor: 8222 │         │   Monitor: 8222 │         │   Monitor: 8222 │
│   Leafnode: 7422│         │                 │         │                 │
│   NSC: JWT Auth │         │   NSC: JWT Auth │         │   NSC: JWT Auth │
└─────────────────┘         └─────────────────┘         └─────────────────┘
```

## Security Features

- **NSC JWT Authentication**: Cryptographic key-based authentication with NATS Security Configurator
- **Mutual TLS**: All connections encrypted with certificate-based authentication
- **Account Isolation**: Separate accounts with granular permissions and expiration
- **Certificate Authority**: Self-signed CA for internal PKI (production: use external CA)
- **Container Security**: Non-root execution, read-only filesystem, security options
- **Audit Trails**: Comprehensive logging and monitoring

## Directory Structure

```
NATS/
├── hub-deployment/
│   ├── Dockerfile
│   ├── docker-compose.yml
│   ├── nats-hub.conf           # NSC-enabled configuration
│   └── nats-hub-simple.conf    # Simple TLS configuration
├── leaf-deployment/
│   ├── Dockerfile
│   ├── docker-compose.yml
│   └── nats-leaf.conf
├── shared-certs/               # TLS certificates (generated)
├── credentials/                # NSC user credentials (generated)
├── nsc-store/                  # NSC operator and account store
├── nsc-accounts.conf           # Generated NSC configuration
├── scripts/
│   ├── setup-nsc.sh           # NSC initialization
│   ├── generate-certs.sh      # Certificate generation
│   ├── deploy-hub.sh          # Hub deployment
│   ├── deploy-leaf.sh         # Leaf deployment
│   ├── test-cluster.sh        # Comprehensive testing
│   └── manage-cluster.sh      # Cluster management
└── README.md
```

## Quick Start

### Prerequisites

- Docker and Docker Compose v2+ installed on all machines
- Go 1.19+ (for NSC installation)
- Network connectivity between machines on required ports
- NATS CLI tool for testing (optional)

### Step 1: Initialize NSC (NATS Security Configurator)

On the hub machine:

```bash
cd scripts/
./setup-nsc.sh
```

This creates:
- **Operator**: ProductionOperator with JWT-based authentication
- **Accounts**: SYS, SECURE_ACCOUNT, LEAF_ACCOUNT
- **Users**: sys_admin, secure_user, leaf_user with cryptographic credentials
- **Configuration**: nsc-accounts.conf with embedded JWTs

### Step 2: Generate TLS Certificates

```bash
cd scripts/
./generate-certs.sh
```

### Step 3: Deploy Hub (Machine 1)

```bash
cd scripts/
./deploy-hub.sh
```

The hub will be accessible at:
- **NATS**: `tls://HUB_IP:4222`
- **Monitor**: `http://HUB_IP:8222`
- **Leafnode**: `tls://HUB_IP:7422`

### Step 4: Deploy Leaf Nodes (Machine 2, 3, ...)

Copy required files to each leaf machine:
```bash
# Copy from hub machine to leaf machine
scp -r shared-certs/ user@leaf-machine:~/NATS/
scp -r credentials/ user@leaf-machine:~/NATS/
scp nsc-accounts.conf user@leaf-machine:~/NATS/
```

On each leaf machine:
```bash
cd scripts/
./deploy-leaf.sh <HUB_IP_ADDRESS>
```

Example:
```bash
./deploy-leaf.sh 192.168.1.100
```

### Step 5: Test Deployment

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

Test cross-cluster communication:
```bash
cd scripts/
./test-cluster.sh connection <HUB_IP>
```

## NSC Account Configuration

### SYS Account
- **User**: `sys_admin`
- **Purpose**: System monitoring and management
- **Authentication**: JWT credentials (`credentials/sys_admin.creds`)
- **Permissions**: Full access to `$SYS.>` subjects

### SECURE_ACCOUNT
- **User**: `secure_user`
- **Purpose**: Main application account
- **Authentication**: JWT credentials (`credentials/secure_user.creds`)
- **Permissions**: 
  - Publish: `secure.>`, `public.>`, `app.>`
  - Subscribe: `secure.>`, `public.>`, `app.>`, `_INBOX.>`

### LEAF_ACCOUNT
- **User**: `leaf_user`
- **Purpose**: Leaf node operations
- **Authentication**: JWT credentials (`credentials/leaf_user.creds`)
- **Permissions**:
  - Publish: `leaf.>`, `public.>`, `app.>`
  - Subscribe: `leaf.>`, `public.>`, `app.>`, `_INBOX.>`

## Network Ports

| Service | Port | Protocol | Purpose |
|---------|------|----------|---------|
| NATS Client | 4222 | TLS | Client connections |
| HTTP Monitor | 8222 | HTTP | Monitoring and stats |
| Leafnode | 7422 | TLS | Hub-to-leaf connections |

## Management Commands

### Cluster Status
```bash
cd scripts/
./manage-cluster.sh status [server_ip]
```

### View Logs
```bash
cd scripts/
./manage-cluster.sh logs hub
./manage-cluster.sh logs leaf
```

### Real-time Monitoring
```bash
cd scripts/
./manage-cluster.sh monitor [server_ip]
```

### NSC Account Management
```bash
cd scripts/
./manage-cluster.sh accounts
```

### Backup Configuration
```bash
cd scripts/
./manage-cluster.sh backup
```

### Certificate Rotation
```bash
cd scripts/
./manage-cluster.sh rotate-certs
```

## Testing Commands

### Basic JWT Connection Test
```bash
nats pub \
  --creds=credentials/secure_user.creds \
  --tlscert=shared-certs/client-cert.pem \
  --tlskey=shared-certs/client-key.pem \
  --tlsca=shared-certs/ca.pem \
  --server=tls://HUB_IP:4222 \
  "test.message" \
  "Hello NSC World"
```

### Performance Testing
```bash
cd scripts/
./test-cluster.sh performance <server_ip>
```

### Security Testing
```bash
cd scripts/
./test-cluster.sh security <server_ip>
```

### Monitor Server Status
```bash
curl -s http://HUB_IP:8222/varz | jq '{server_name, connections, in_msgs, out_msgs}'
```

### Check Account Information
```bash
curl -s http://HUB_IP:8222/accountz | jq '.account_detail'
```

## Monitoring and Observability

### Health Checks
- Automatic health checks every 30 seconds
- Service restart on failure
- Status monitoring via HTTP endpoints

### Metrics Collection
```bash
# Server metrics
curl -s http://HUB_IP:8222/varz

# Connection details
curl -s http://HUB_IP:8222/connz

# Account statistics
curl -s http://HUB_IP:8222/accountz

# Leafnode connections
curl -s http://HUB_IP:8222/leafz
```

### Log Management
- Structured JSON logging
- Automatic log rotation
- Centralized log collection ready

## Production Enhancements

### Security Hardening
```bash
# Use external Certificate Authority
# Implement certificate rotation policies
# Use secrets management (HashiCorp Vault, AWS Secrets Manager)
# Enable audit logging
# Configure firewall rules
```

### High Availability
```bash
# Deploy multiple hub instances with clustering
# Use load balancers for client connections
# Implement backup and recovery procedures
# Multi-region deployment strategies
```

### Performance Optimization
```bash
# Monitor resource usage and set limits
# Configure appropriate connection limits
# Implement message persistence with JetStream
# Use SSD storage for better performance
```

### Monitoring Integration
```bash
# Prometheus metrics collection
# Grafana dashboards
# ELK stack for log analysis
# PagerDuty/Slack alerting
```

## NSC Operations

### Add New User
```bash
cd nsc-store
nsc add user --account SECURE_ACCOUNT new_user
nsc edit user --account SECURE_ACCOUNT new_user --allow-pub 'app.>' --allow-sub 'app.>'
nsc generate creds --account SECURE_ACCOUNT --name new_user > ../credentials/new_user.creds
```

### Update Account Permissions
```bash
cd nsc-store
nsc edit user --account SECURE_ACCOUNT secure_user --allow-pub 'new.subject.>'
nsc generate config --mem-resolver --config-file ../nsc-accounts.conf
# Restart NATS servers to apply changes
```

### Account Expiration
```bash
cd nsc-store
nsc edit user --account SECURE_ACCOUNT secure_user --expiry 30d
```

### Revoke User Access
```bash
cd nsc-store
nsc revoke user --account SECURE_ACCOUNT --name compromised_user
```

## Troubleshooting

### Check Container Status
```bash
docker compose ps
docker compose logs nats-hub
docker compose logs nats-leaf
```

### Verify NSC Configuration
```bash
cd nsc-store
nsc validate
nsc describe operator
nsc describe account SECURE_ACCOUNT
```

### Test JWT Credentials
```bash
nats server check jwt --creds credentials/secure_user.creds
```

### Network Connectivity
```bash
# Test port connectivity
telnet HUB_IP 4222
telnet HUB_IP 7422

# Test TLS handshake
openssl s_client -connect HUB_IP:4222 \
  -cert shared-certs/client-cert.pem \
  -key shared-certs/client-key.pem \
  -CAfile shared-certs/ca.pem
```

### Common Issues

1. **JWT Authentication Errors**: Verify credentials file format and account permissions
2. **Certificate Errors**: Ensure certificates are copied to all machines and have correct permissions
3. **Network Connectivity**: Verify firewall rules and port accessibility
4. **Leafnode Connection Issues**: Check hub IP address and TLS configuration

## Scaling

### Adding New Leaf Nodes
1. Copy `shared-certs/`, `credentials/`, and `nsc-accounts.conf` to new machine
2. Run `./deploy-leaf.sh <HUB_IP>` on new machine
3. Verify connection via monitoring endpoints

### Hub Clustering (Advanced)
```bash
# Configure multiple hubs with cluster routing
# Use external load balancers
# Implement shared storage for JetStream
```

## Security Best Practices

### Production Checklist
- [ ] Use external Certificate Authority
- [ ] Implement certificate rotation (30-90 days)
- [ ] Use secrets management system
- [ ] Enable comprehensive audit logging
- [ ] Configure network segmentation
- [ ] Implement monitoring and alerting
- [ ] Regular security assessments
- [ ] Backup and disaster recovery procedures

### Compliance
- SOC2 Type II ready
- GDPR compliant logging
- HIPAA compatible with proper configuration
- PCI-DSS ready with additional hardening

## References

- [NATS Official Documentation](https://nats.io/)
- [NSC (NATS Security Configurator)](https://github.com/nats-io/nsc)
- [NATS JWT Authentication](https://docs.nats.io/running-a-nats-service/configuration/securing_nats/jwt)
- [NATS Leafnodes](https://docs.nats.io/running-a-nats-service/configuration/leafnodes)
- [Docker Security Best Practices](https://docs.docker.com/engine/security/)

## Support

For issues and questions:
1. Check container logs: `docker compose logs`
2. Verify NSC configuration: `nsc validate`
3. Test network connectivity between machines
4. Review NATS server configuration files
5. Check certificate validity and permissions

---

**Production Ready**: This setup includes enterprise-grade security, monitoring, and management capabilities suitable for production deployments.

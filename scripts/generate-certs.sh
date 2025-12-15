#!/bin/bash

CERT_DIR="../shared-certs"
mkdir -p $CERT_DIR

# Generate CA private key
openssl genrsa -out $CERT_DIR/ca-key.pem 4096

# Generate CA certificate
openssl req -new -x509 -days 3650 -key $CERT_DIR/ca-key.pem -sha256 -out $CERT_DIR/ca.pem -subj "/C=US/ST=CA/L=SF/O=NATS-Cluster/CN=NATS-CA"

# Generate server private key
openssl genrsa -out $CERT_DIR/server-key.pem 4096

# Generate server certificate signing request
openssl req -subj "/C=US/ST=CA/L=SF/O=NATS-Cluster/CN=nats-hub" -sha256 -new -key $CERT_DIR/server-key.pem -out $CERT_DIR/server.csr

# Generate server certificate with SAN
cat > $CERT_DIR/server-ext.cnf << EOF
subjectAltName = DNS:nats-hub,DNS:localhost,IP:127.0.0.1,IP:0.0.0.0
extendedKeyUsage = serverAuth,clientAuth
EOF

openssl x509 -req -days 3650 -sha256 -in $CERT_DIR/server.csr -CA $CERT_DIR/ca.pem -CAkey $CERT_DIR/ca-key.pem -out $CERT_DIR/server-cert.pem -extfile $CERT_DIR/server-ext.cnf -CAcreateserial

# Generate client private key
openssl genrsa -out $CERT_DIR/client-key.pem 4096

# Generate client certificate signing request
openssl req -subj "/C=US/ST=CA/L=SF/O=NATS-Cluster/CN=nats-client" -new -key $CERT_DIR/client-key.pem -out $CERT_DIR/client.csr

# Generate client certificate
echo "extendedKeyUsage = clientAuth" > $CERT_DIR/client-ext.cnf
openssl x509 -req -days 3650 -sha256 -in $CERT_DIR/client.csr -CA $CERT_DIR/ca.pem -CAkey $CERT_DIR/ca-key.pem -out $CERT_DIR/client-cert.pem -extfile $CERT_DIR/client-ext.cnf -CAcreateserial

# Clean up
rm $CERT_DIR/server.csr $CERT_DIR/client.csr $CERT_DIR/server-ext.cnf $CERT_DIR/client-ext.cnf

# Set permissions
chmod 600 $CERT_DIR/*-key.pem
chmod 644 $CERT_DIR/*.pem

echo "Certificates generated in $CERT_DIR/"

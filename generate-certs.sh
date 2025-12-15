#!/bin/bash

# Generate CA private key
openssl genrsa -out certs/ca-key.pem 4096

# Generate CA certificate
openssl req -new -x509 -days 365 -key certs/ca-key.pem -sha256 -out certs/ca.pem -subj "/C=US/ST=CA/L=San Francisco/O=NATS/CN=NATS-CA"

# Generate server private key
openssl genrsa -out certs/server-key.pem 4096

# Generate server certificate signing request
openssl req -subj "/C=US/ST=CA/L=San Francisco/O=NATS/CN=nats-hub" -sha256 -new -key certs/server-key.pem -out certs/server.csr

# Generate server certificate
echo subjectAltName = DNS:nats-hub,DNS:localhost,IP:127.0.0.1 >> certs/extfile.cnf
echo extendedKeyUsage = serverAuth >> certs/extfile.cnf
openssl x509 -req -days 365 -sha256 -in certs/server.csr -CA certs/ca.pem -CAkey certs/ca-key.pem -out certs/server-cert.pem -extfile certs/extfile.cnf -CAcreateserial

# Generate client private key
openssl genrsa -out certs/client-key.pem 4096

# Generate client certificate signing request
openssl req -subj "/C=US/ST=CA/L=San Francisco/O=NATS/CN=nats-client" -new -key certs/client-key.pem -out certs/client.csr

# Generate client certificate
echo extendedKeyUsage = clientAuth > certs/extfile-client.cnf
openssl x509 -req -days 365 -sha256 -in certs/client.csr -CA certs/ca.pem -CAkey certs/ca-key.pem -out certs/client-cert.pem -extfile certs/extfile-client.cnf -CAcreateserial

# Clean up
rm certs/server.csr certs/client.csr certs/extfile.cnf certs/extfile-client.cnf

chmod 600 certs/*-key.pem
chmod 644 certs/*.pem

echo "Certificates generated successfully!"

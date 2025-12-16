#!/bin/bash

# NATS Security Configurator Setup Script
set -e

echo "Setting up NATS Security Configurator (NSC)..."

# Add Go bin to PATH
export PATH=$PATH:$(go env GOPATH)/bin

# Check if NSC is installed
if ! command -v nsc &> /dev/null; then
    echo "Installing NSC..."
    go install github.com/nats-io/nsc/v2@latest
fi

# Clean up any existing setup
rm -rf nsc-store

# Create NSC directory structure
mkdir -p nsc-store
cd nsc-store

# Initialize operator
echo "Creating operator..."
nsc init --name ProductionOperator --dir .

# The init command creates a default account, let's rename it and add our accounts
echo "Setting up accounts..."

# Add SECURE_ACCOUNT
nsc add account SECURE_ACCOUNT
nsc add user --account SECURE_ACCOUNT secure_user
nsc edit user --account SECURE_ACCOUNT secure_user \
    --allow-pub 'secure.>,public.>,app.>' \
    --allow-sub 'secure.>,public.>,app.>,_INBOX.>'

# Add LEAF_ACCOUNT  
nsc add account LEAF_ACCOUNT
nsc add user --account LEAF_ACCOUNT leaf_user
nsc edit user --account LEAF_ACCOUNT leaf_user \
    --allow-pub 'leaf.>,public.>,app.>' \
    --allow-sub 'leaf.>,public.>,app.>,_INBOX.>'

# Generate account server configuration
echo "Generating account server config..."
nsc generate config --mem-resolver --config-file ../nsc-accounts.conf

# Generate user credentials
echo "Generating user credentials..."
mkdir -p ../credentials

# Get the system account info
SYS_ACCOUNT=$(nsc list accounts | grep SYS | awk '{print $1}' || echo "SYS")
if [ "$SYS_ACCOUNT" != "SYS" ]; then
    # If no SYS account exists, the default account serves as system account
    DEFAULT_ACCOUNT=$(nsc list accounts | head -2 | tail -1 | awk '{print $1}')
    nsc generate creds --account $DEFAULT_ACCOUNT --user $DEFAULT_ACCOUNT > ../credentials/sys_admin.creds
else
    nsc generate creds --account SYS --user sys > ../credentials/sys_admin.creds
fi

nsc generate creds --account SECURE_ACCOUNT --user secure_user > ../credentials/secure_user.creds
nsc generate creds --account LEAF_ACCOUNT --user leaf_user > ../credentials/leaf_user.creds

cd ..

echo "NSC setup complete!"
echo "Credentials stored in: credentials/"
echo "Account config: nsc-accounts.conf"
echo ""
echo "Account Summary:"
nsc-store && nsc list accounts

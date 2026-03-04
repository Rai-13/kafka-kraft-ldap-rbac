#!/bin/bash
mkdir -p certs
# Generate RSA private key
openssl genrsa -out certs/mds-keypair.pem 2048
# Extract public key
openssl rsa -in certs/mds-keypair.pem -outform PEM -pubout -out certs/mds-public.pem
echo "MDS keypair generated in ./certs/"
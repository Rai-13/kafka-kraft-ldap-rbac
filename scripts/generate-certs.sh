#!/bin/bash
set -e

CERT_DIR="./certs/ssl"
mkdir -p $CERT_DIR
PASS="password123"

echo "1. Generating CA"
openssl req -new -x509 -keyout $CERT_DIR/snakeoil-ca-1.key -out $CERT_DIR/snakeoil-ca-1.crt -days 365 -nodes -subj "/CN=confluent-ca"

for service in broker1 broker2 broker3 schema-registry control-center
do
    echo "2. Creating keystore for $service"
    keytool -genkey -keystore $CERT_DIR/kafka.$service.keystore.jks -alias $service -validity 365 -keyalg RSA \
      -dname "CN=$service, OU=Banking, O=YourBank, L=NewYork, ST=NY, C=US" -keypass $PASS -storepass $PASS

    echo "3. Creating CSR for $service"
    keytool -keystore $CERT_DIR/kafka.$service.keystore.jks -certreq -file $CERT_DIR/$service.csr -alias $service -keypass $PASS -storepass $PASS

    echo "4. Signing CSR for $service"
    openssl x509 -req -CA $CERT_DIR/snakeoil-ca-1.crt -CAkey $CERT_DIR/snakeoil-ca-1.key -in $CERT_DIR/$service.csr -out $CERT_DIR/$service-ca1-signed.crt -days 365 -CAcreateserial

    echo "5. Importing CA and Signed Cert into $service keystore"
    keytool -keystore $CERT_DIR/kafka.$service.keystore.jks -alias CARoot -import -file $CERT_DIR/snakeoil-ca-1.crt -storepass $PASS -noprompt
    keytool -keystore $CERT_DIR/kafka.$service.keystore.jks -alias $service -import -file $CERT_DIR/$service-ca1-signed.crt -storepass $PASS -noprompt
done

echo "6. Creating Truststore"
keytool -keystore $CERT_DIR/kafka.truststore.jks -alias CARoot -import -file $CERT_DIR/snakeoil-ca-1.crt -storepass $PASS -noprompt

echo "Certificates generated in $CERT_DIR"
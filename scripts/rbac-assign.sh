#!/bin/bash
set -e

MDS="https://localhost:8090"
CA_CERT="../certs/ssl/snakeoil-ca-1.crt"
USER="kafka-admin"
PASS="Admin@1234"

echo "1. Getting cluster ID..."
# Using -k because certificate is issued for CN=broker1, not localhost
CLUSTER_ID=$(curl -sk -u $USER:$PASS $MDS/v1/metadata/id | jq -r .id)

if [ "$CLUSTER_ID" == "null" ] || [ -z "$CLUSTER_ID" ]; then
    echo "Error: Could not retrieve Cluster ID from MDS at $MDS"
    exit 1
fi
echo "Cluster ID: $CLUSTER_ID"

echo -e "\n2. Creating admin properties inside broker1..."
docker exec broker1 bash -c "cat <<EOF > /tmp/kafka-admin.properties
sasl.mechanism=PLAIN
security.protocol=SASL_SSL
ssl.truststore.location=/etc/kafka/secrets/kafka.truststore.jks
ssl.truststore.password=password123
ssl.keystore.location=/etc/kafka/secrets/kafka.broker1.keystore.jks
ssl.keystore.password=password123
ssl.endpoint.identification.algorithm=
sasl.jaas.config=org.apache.kafka.common.security.plain.PlainLoginModule required username=\"kafka-admin\" password=\"Admin@1234\";
EOF"

echo -e "\n3. Assigning SystemAdmin to Group:kafka-admins..."
curl -sk -u $USER:$PASS -X POST "$MDS/security/1.0/principals/Group:kafka-admins/roles/SystemAdmin" \
  -H "Content-Type: application/json" \
  -d "{\"clusters\":{\"kafka-cluster\":\"$CLUSTER_ID\"}}" | jq .

echo -e "\n4. Using kafka-acls for Group:kafka-developers on Topic:app-events..."
docker exec broker1 kafka-acls --bootstrap-server localhost:9093 \
  --command-config /tmp/kafka-admin.properties \
  --add --allow-principal Group:kafka-developers \
  --operation Read --operation Write --operation Describe --operation Create \
  --topic app-events

echo -e "\n5. Using kafka-acls for Group:kafka-developers on ConsumerGroup:app-*..."
docker exec broker1 kafka-acls --bootstrap-server localhost:9093 \
  --command-config /tmp/kafka-admin.properties \
  --add --allow-principal Group:kafka-developers \
  --operation Read --operation Describe \
  --group 'app-*' --resource-pattern-type prefixed

echo -e "\n Done"

#!/bin/bash
set -e

MDS="http://localhost:8090"
USER="kafka-admin"
PASS="Admin@1234"

echo "Getting cluster ID..."
CLUSTER_ID=$(curl -s -u $USER:$PASS $MDS/v1/metadata/id | jq -r .id)
echo "Cluster ID: $CLUSTER_ID"

echo -e "\n1. Assigning SystemAdmin to Group:kafka-admins..."
curl -s -u $USER:$PASS -X POST "$MDS/security/1.0/principals/Group:kafka-admins/roles/SystemAdmin" \
  -H "Content-Type: application/json" \
  -d "{\"clusters\":{\"kafka-cluster\":\"$CLUSTER_ID\"}}" | jq .

echo -e "\n2. Using kafka-acls for Group:kafka-developers on Topic:app-events..."
docker exec broker1 kafka-acls --bootstrap-server broker1:9092 \
  --add --allow-principal Group:kafka-developers \
  --operation Read --operation Write --operation Describe --operation Create \
  --topic app-events

echo -e "\n3. Using kafka-acls for Group:kafka-developers on ConsumerGroup:app-*..."
docker exec broker1 kafka-acls --bootstrap-server broker1:9092 \
  --add --allow-principal Group:kafka-developers \
  --operation Read --operation Describe \
  --group 'app-*' --resource-pattern-type prefixed

echo -e "\n Done"

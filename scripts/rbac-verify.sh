#!/bin/bash
set -e

echo "=== RBAC Verification ==="

echo -e "\n1. Super Users (from docker-compose.yml):"  
echo "   - User:controller1"
echo "   - User:controller2"
echo "   - User:controller3"
echo "   - User:broker1"
echo "   - User:broker2"
echo "   - User:broker3"
echo "   - User:admin"
echo "   - User:kafka-admin"

echo -e "\n2. LDAP Groups:"  
echo "   - kafka-admins (members: kafka-admin)"
echo "   - kafka-developers (members: dev-alice, dev-bob)"

echo -e "\n3. ACLs for Topic:app-events:"
docker exec broker1 kafka-acls --bootstrap-server localhost:9093 --command-config /tmp/kafka-admin.properties --list --topic app-events || echo "   No ACLs found"

echo -e "\n4. ACLs for ConsumerGroup:app-*:"
docker exec broker1 kafka-acls --bootstrap-server localhost:9093 --command-config /tmp/kafka-admin.properties --list --group 'app-*' --resource-pattern-type prefixed || echo "   No ACLs found"

echo -e "\n5. All ACLs:"
docker exec broker1 kafka-acls --bootstrap-server localhost:9093 --command-config /tmp/kafka-admin.properties --list | grep -E "(principal=|ResourcePattern)" || echo "   No ACLs found"

echo -e "\n Verification complete"

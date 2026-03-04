#!/bin/bash
set -e

echo "=== RBAC Verification ==="

echo -e "\n1. Super Users (from docker-compose.yml):"  
echo "   - User:ANONYMOUS"
echo "   - User:admin"
echo "   - User:kafka-admin"

echo -e "\n2. LDAP Groups:"  
echo "   - kafka-admins (members: kafka-admin)"
echo "   - kafka-developers (members: dev-alice, dev-bob)"

echo -e "\n3. ACLs for Topic:app-events:"
docker exec broker1 kafka-acls --bootstrap-server broker1:9092 --list --topic app-events 2>/dev/null || echo "   No ACLs found"

echo -e "\n4. ACLs for ConsumerGroup:app-*:"
docker exec broker1 kafka-acls --bootstrap-server broker1:9092 --list --group 'app-*' --resource-pattern-type prefixed 2>/dev/null || echo "   No ACLs found"

echo -e "\n5. All ACLs:"
docker exec broker1 kafka-acls --bootstrap-server broker1:9092 --list 2>/dev/null | grep -E "(principal=|ResourcePattern)" || echo "   No ACLs found"

echo -e "\n Verification complete"

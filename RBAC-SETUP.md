# RBAC Setup Summary

## What's Configured

### 1. LDAP Groups
- **kafka-admins**: Contains `kafka-admin` user
- **kafka-developers**: Contains `dev-alice` and `dev-bob` users

### 2. Permissions

#### kafka-admins group (via SUPER_USERS)
- Full cluster admin access (configured in docker-compose.yml)
- Can manage all resources

#### kafka-developers group (via ACLs)
- **Topic: app-events**
  - READ, WRITE, DESCRIBE, CREATE operations
- **Consumer Group: app-*** (prefix)
  - READ, DESCRIBE operations

## Scripts

### Assign Permissions
```bash
./scripts/rbac-assign.sh
```

### Verify Permissions
```bash
./scripts/rbac-verify.sh
```

## Test Access

### As kafka-admin (admin user)
```bash
docker exec broker1 kafka-topics --bootstrap-server localhost:9093 \
  --command-config /tmp/kafka-admin.properties --list
```

### As dev-alice (developer user)
```bash
# Create topic (will work on app-events)
docker exec broker1 kafka-topics --bootstrap-server localhost:9093 \
  --command-config /tmp/dev-alice.properties \
  --create --topic app-events --partitions 3 --replication-factor 3

# Produce messages
docker exec broker1 kafka-console-producer --bootstrap-server localhost:9093 \
  --producer.config /tmp/dev-alice.properties --topic app-events

# Consume messages
docker exec broker1 kafka-console-consumer --bootstrap-server localhost:9093 \
  --consumer.config /tmp/dev-alice.properties \
  --topic app-events --group app-consumer-1 --from-beginning
```

## Client Configuration Files

Create these files in the broker container for testing:

**/tmp/kafka-admin.properties**
```properties
sasl.mechanism=PLAIN
security.protocol=SASL_SSL
ssl.truststore.location=/tmp/conf/ssl/kafka.truststore.jks
ssl.truststore.password=password123
ssl.keystore.location=/tmp/conf/ssl/kafka.broker1.keystore.jks
ssl.keystore.password=password123
ssl.endpoint.identification.algorithm=
sasl.jaas.config=org.apache.kafka.common.security.plain.PlainLoginModule required username="kafka-admin" password="Admin@1234";
```

**/tmp/dev-alice.properties**
```properties
sasl.mechanism=PLAIN
security.protocol=SASL_SSL
ssl.truststore.location=/tmp/conf/ssl/kafka.truststore.jks
ssl.truststore.password=password123
sasl.jaas.config=org.apache.kafka.common.security.plain.PlainLoginModule required username="dev-alice" password="Dev@1234";
```

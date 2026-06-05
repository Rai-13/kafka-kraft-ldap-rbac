# Confluent Kafka KRaft + LDAP RBAC POC

A production-ready proof-of-concept for Confluent Kafka with KRaft mode, LDAP authentication, and RBAC authorization.

## Architecture

- **3 Dedicated Controllers** (Nodes 1-3)
- **3 Dedicated Brokers** (Nodes 4-6)
- **OpenLDAP** for user/group management
- **Confluent MDS** for RBAC token management
- **SASL/PLAIN** authentication
- **ACL-based** authorization

## Components

| Service | Port | Description |
|---------|------|-------------|
| broker1 | 9092, 9093, 8090 | Kafka broker + MDS |
| broker2 | 9192, 9193, 8091 | Kafka broker + MDS |
| broker3 | 9292, 9293, 8092 | Kafka broker + MDS |
| openldap | 389 | LDAP server |
| phpldapadmin | 8080 | LDAP web UI |
| schema-registry | 8081 | Schema Registry |
| control-center | 9021 | Confluent Control Center |

## Quick Start

### 1. Generate MDS Token Keys
MDS requires a key pair to sign and verify bearer tokens.
```bash
mkdir -p certs
openssl genrsa -out certs/mds-keypair.pem 2048
openssl rsa -in certs/mds-keypair.pem -pubout -out certs/mds-public.pem
```

### 2. Generate SSL Certificates (mTLS)
Run the provided script to create the CA, broker/service keystores, and the shared truststore.
```bash
chmod +x scripts/generate-certs.sh
./scripts/generate-certs.sh
```
```bash
sudo cp certs/ssl/kafka.broker1.keystore.jks certs/ssl/kafka.controller1.keystore.jks
sudo cp certs/ssl/kafka.broker2.keystore.jks certs/ssl/kafka.controller2.keystore.jks
sudo cp certs/ssl/kafka.broker3.keystore.jks certs/ssl/kafka.controller3.keystore.jks
```

### 3. Start the Cluster
```bash
# Use -v if you are changing node IDs or architecture
docker compose down -v && docker compose up -d
```

### 4. Wait for MDS to be Ready
Check the health of the Metadata Service on Broker 1.
```bash
curl -k -u kafka-admin:Admin@1234 https://localhost:8090/v1/metadata/id
```

### 5. Assign RBAC Permissions
```bash
./scripts/rbac-assign.sh
```

### 4. Verify Permissions
```bash
./scripts/rbac-verify.sh
```

## LDAP Users & Groups

### Users
| Username | Password | Group | Role |
|----------|----------|-------|------|
| kafka-admin | Admin@1234 | kafka-admins | SystemAdmin |
| dev-alice | Dev@1234 | kafka-developers | Developer |
| dev-bob | DevBob@1234 | kafka-developers | Developer |

### Groups
- **kafka-admins**: Full cluster admin access
- **kafka-developers**: Limited access to app-events topic and app-* consumer groups

## RBAC Permissions

### kafka-admins Group
- **Role**: SystemAdmin (via SUPER_USERS)
- **Access**: Full cluster administration

### kafka-developers Group
- **Topic: app-events**
  - READ, WRITE, DESCRIBE, CREATE
- **Consumer Group: app-***
  - READ, DESCRIBE (prefix pattern)

## Testing

### Create Topic
```bash
docker exec broker1 kafka-topics --bootstrap-server localhost:9093 \
  --command-config /tmp/kafka-admin.properties \
  --create --topic app-events --partitions 3 --replication-factor 3
```

### Produce Messages (as dev-alice)
```bash
docker exec -it broker1 kafka-console-producer \
  --bootstrap-server localhost:9093 \
  --topic app-events \
  --producer.config /tmp/dev-alice.properties
```

### Consume Messages (as dev-alice)
```bash
docker exec -it broker1 kafka-console-consumer \
  --bootstrap-server localhost:9093 \
  --topic app-events \
  --group app-consumer-1 \
  --from-beginning \
  --consumer-property sasl.mechanism=PLAIN \
  --consumer-property security.protocol=SASL_PLAINTEXT \
  --consumer-property 'sasl.jaas.config=org.apache.kafka.common.security.plain.PlainLoginModule required username="dev-alice" password="Dev@1234";'
```

### Test Unauthorized Access
```bash
# dev-alice trying to access unauthorized topic (should fail)
docker exec broker1 kafka-topics --bootstrap-server localhost:9093 \
  --list \
  --command-config <(cat <<EOF
sasl.mechanism=PLAIN
security.protocol=SASL_PLAINTEXT
sasl.jaas.config=org.apache.kafka.common.security.plain.PlainLoginModule required username="dev-alice" password="Dev@1234";
EOF
)
```

## Access Web UIs

### phpLDAPadmin
- URL: http://localhost:8080
- Login DN: `cn=admin,dc=company,dc=com`
- Password: `LdapAdmin@123`

### Confluent Control Center
- URL: http://localhost:9021
- Username: `kafka-admin`
- Password: `Admin@1234`

## Project Structure

```
ldap-confluent-poc/
├── docker-compose.yml          # Main orchestration
├── ldap/
│   └── bootstrap.ldif          # LDAP users/groups
├── kafka/jaas/
│   └── kafka_server_jaas.conf  # SASL config
├── certs/
│   ├── mds-keypair.pem         # MDS token signing key
│   └── mds-public.pem          # MDS token public key
├── scripts/
│   ├── rbac-assign.sh          # Assign permissions
│   └── rbac-verify.sh          # Verify permissions
├── README.md                   # This file
├── RBAC-SETUP.md              # RBAC details
└── MDS-HA.md                  # MDS HA setup
```

## Key Configuration

### LDAP Integration
```yaml
KAFKA_LDAP_JAVA_NAMING_PROVIDER_URL: "ldap://openldap:389"
KAFKA_LDAP_USER_SEARCH_BASE: "ou=users,dc=company,dc=com"
KAFKA_LDAP_GROUP_SEARCH_BASE: "ou=groups,dc=company,dc=com"
```

### RBAC Authorization
```yaml
KAFKA_AUTHORIZER_CLASS_NAME: io.confluent.kafka.security.authorizer.ConfluentServerAuthorizer
KAFKA_SUPER_USERS: "User:ANONYMOUS;User:admin;User:kafka-admin"
```

### MDS Configuration
```yaml
KAFKA_CONFLUENT_METADATA_SERVER_AUTHENTICATION_METHOD: BEARER
KAFKA_CONFLUENT_METADATA_SERVER_LISTENERS: http://0.0.0.0:8090
```

## Troubleshooting

### Check Broker Logs
```bash
docker logs broker1 -f
```

### Check LDAP Connection
```bash
docker exec openldap ldapsearch -x -H ldap://localhost:389 \
  -D "cn=admin,dc=company,dc=com" -w "LdapAdmin@123" \
  -b "dc=company,dc=com"
```

### List All ACLs
```bash
docker exec broker1 kafka-acls --bootstrap-server broker1:9092 --list
```

### Test MDS Endpoint
```bash
curl -u kafka-admin:Admin@1234 http://localhost:8090/v1/metadata/id
```

## Cleanup

```bash
# Stop and remove containers
docker-compose down

# Remove volumes (WARNING: deletes all data)
docker-compose down -v
```

## Production Considerations

1. **SSL/TLS**: Enable encryption for all connections
2. **MDS HA**: Use load balancer for MDS endpoints (see MDS-HA.md)
3. **LDAP HA**: Configure multiple LDAP servers with failover
4. **Monitoring**: Enable JMX metrics and integrate with monitoring tools
5. **Backup**: Regular backups of Kafka data and LDAP
6. **Security**: Rotate keys, use secrets management (Vault, AWS Secrets Manager)

## References

- [Confluent RBAC Documentation](https://docs.confluent.io/platform/current/security/rbac/index.html)
- [Kafka KRaft Mode](https://docs.confluent.io/platform/current/kafka/kraft.html)
- [LDAP Authentication](https://docs.confluent.io/platform/current/kafka/authentication_sasl/authentication_sasl_plain.html)

## License

MIT

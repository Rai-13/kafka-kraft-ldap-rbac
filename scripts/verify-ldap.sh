#!/bin/bash
BASE="dc=company,dc=com"
BIND="cn=admin,dc=company,dc=com"
PASS="LdapAdmin@123"
HOST="ldap://localhost:389"

echo "=== USERS ==="
ldapsearch -x -H $HOST -D $BIND -w $PASS \
  -b "ou=users,$BASE" "(objectClass=inetOrgPerson)" cn mail

echo "\n=== GROUPS ==="
ldapsearch -x -H $HOST -D $BIND -w $PASS \
  -b "ou=groups,$BASE" "(objectClass=groupOfNames)" cn member

# Test bind as kafka-admin
echo "\n=== BIND TEST: kafka-admin ==="
ldapwhoami -x -H $HOST \
  -D "cn=kafka-admin,ou=users,$BASE" -w "Admin@1234"

# Test bind as dev-alice
echo "\n=== BIND TEST: dev-alice ==="
ldapwhoami -x -H $HOST \
  -D "cn=dev-alice,ou=users,$BASE" -w "Dev@1234"

# Test bind as dev-deepak
echo "\n=== BIND TEST: deepak ==="
ldapwhoami -x -H $HOST \
  -D "cn=deepak,ou=users,$BASE" -w "Deepak@123"
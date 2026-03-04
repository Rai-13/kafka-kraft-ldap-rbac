#!/bin/bash
# Add deepak user to LDAP dynamically without cluster restart

set -e

USERNAME="deepak"
PASSWORD="Deepak@123"
GROUP="kafka-developers"

echo "Adding user: $USERNAME to group: $GROUP"

# Create user
cat <<EOF | docker exec -i openldap ldapadd -x -D "cn=admin,dc=company,dc=com" -w "LdapAdmin@123"
dn: cn=$USERNAME,ou=users,dc=company,dc=com
objectClass: inetOrgPerson
cn: $USERNAME
sn: Nishad
mail: $USERNAME@company.com
userPassword: $PASSWORD
EOF

# Add to group
cat <<EOF | docker exec -i openldap ldapmodify -x -D "cn=admin,dc=company,dc=com" -w "LdapAdmin@123"
dn: cn=$GROUP,ou=groups,dc=company,dc=com
changetype: modify
add: member
member: cn=$USERNAME,ou=users,dc=company,dc=com
EOF

echo "✓ User $USERNAME added successfully"
echo "✓ Wait 30 seconds for Kafka to refresh LDAP cache"

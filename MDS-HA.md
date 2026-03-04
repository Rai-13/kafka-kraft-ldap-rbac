# MDS High Availability Setup

## Architecture

**MDS (Metadata Service) runs on EACH broker**, not on controllers. In your setup:
- broker1: MDS on port 8090
- broker2: MDS on port 8091  
- broker3: MDS on port 8092

All brokers share the same token keys and LDAP config, so they can validate tokens issued by any broker.

## Current Setup (Single Point of Failure)

```
Client → http://broker1:8090 (MDS)
```

If broker1 goes down, MDS is unavailable.

## HA Solution: Load Balancer

### Option 1: HAProxy (Recommended)

Add to docker-compose.yml:

```yaml
  haproxy:
    image: haproxy:2.8
    container_name: haproxy-mds
    ports:
      - "8090:8090"  # MDS load balanced endpoint
    volumes:
      - ./haproxy/haproxy.cfg:/usr/local/etc/haproxy/haproxy.cfg:ro
    networks:
      - kraft-net
    depends_on:
      - broker1
      - broker2
      - broker3
```

Create `haproxy/haproxy.cfg`:

```
global
    log stdout format raw local0

defaults
    log     global
    mode    http
    option  httplog
    timeout connect 5000ms
    timeout client  50000ms
    timeout server  50000ms

frontend mds_frontend
    bind *:8090
    default_backend mds_backend

backend mds_backend
    balance roundrobin
    option httpchk GET /security/1.0/authenticate
    http-check expect status 200
    server broker1 broker1:8090 check
    server broker2 broker2:8091 check
    server broker3 broker3:8092 check
```

### Option 2: Nginx

```yaml
  nginx:
    image: nginx:alpine
    container_name: nginx-mds
    ports:
      - "8090:8090"
    volumes:
      - ./nginx/nginx.conf:/etc/nginx/nginx.conf:ro
    networks:
      - kraft-net
```

Create `nginx/nginx.conf`:

```nginx
events {
    worker_connections 1024;
}

http {
    upstream mds_cluster {
        least_conn;
        server broker1:8090 max_fails=3 fail_timeout=30s;
        server broker2:8091 max_fails=3 fail_timeout=30s;
        server broker3:8092 max_fails=3 fail_timeout=30s;
    }

    server {
        listen 8090;
        
        location / {
            proxy_pass http://mds_cluster;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
        }
    }
}
```

## Client Configuration

### Before (Single MDS)
```bash
MDS="http://localhost:8090"
```

### After (HA MDS via Load Balancer)
```bash
MDS="http://localhost:8090"  # Now points to HAProxy/Nginx
```

Or configure multiple endpoints:

```bash
MDS_ENDPOINTS="http://broker1:8090,http://broker2:8091,http://broker3:8092"
```

## Verification

Test each MDS endpoint:

```bash
# Test broker1 MDS
curl -u kafka-admin:Admin@1234 http://localhost:8090/v1/metadata/id

# Test broker2 MDS  
curl -u kafka-admin:Admin@1234 http://localhost:8091/v1/metadata/id

# Test broker3 MDS
curl -u kafka-admin:Admin@1234 http://localhost:8092/v1/metadata/id
```

All should return the same cluster ID.

## Production Recommendations

1. **External Load Balancer**: Use AWS ALB, Azure Load Balancer, or F5
2. **Health Checks**: Monitor `/security/1.0/authenticate` endpoint
3. **SSL/TLS**: Enable HTTPS for MDS in production
4. **Token Replication**: Ensure all brokers share the same keypair files
5. **LDAP HA**: Use multiple LDAP servers with failover

## Key Points

- ✅ MDS runs on **every broker** (not controllers)
- ✅ All brokers use the **same token keys** (mds-keypair.pem)
- ✅ All brokers connect to the **same LDAP**
- ✅ Tokens issued by one broker are valid on all brokers
- ✅ Use load balancer for automatic failover

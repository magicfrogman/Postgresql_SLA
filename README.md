# PostgreSQL SLA utilities

This repository provides ad-hoc operations helpers for PostgreSQL. The `scripts/pg11_health_check.sql` script gathers key health
and capacity indicators for PostgreSQL 11 clusters.

## PostgreSQL 11 health check (SQL)
The SQL health check script prints multi-section diagnostics for connections, locks, replication, WAL, autovacuum, and storage.

### Prerequisites
- PostgreSQL 11 server
- `psql` client available in `PATH`
- Connection environment variables: `PGHOST`, `PGPORT`, `PGUSER`, and optionally `PGPASSWORD` or `.pgpass`

### Usage
Run the SQL script directly with `psql` so that each section is printed in sequence:
```bash
cd scripts
PGHOST=127.0.0.1 PGPORT=5432 PGUSER=postgres PGPASSWORD=secret \
  psql -v ON_ERROR_STOP=1 -f pg11_health_check.sql postgres
```

The output is plain text so it can be redirected for archival:
```bash
psql -v ON_ERROR_STOP=1 -f pg11_health_check.sql postgres > pg11_health_$(date +%Y%m%d%H%M%S).log
```

### What it checks
- Instance metadata: server version, uptime, recovery role
- Key settings: data directory, connection and memory limits
- Connections: active sessions, oldest running queries
- Locks: blocking chains via `pg_blocking_pids`
- Replication: slots, sender/receiver state, WAL lag
- WAL and archiver: current LSN, replay lag, archiver counters
- Database health: sizes, dead tuples, vacuum history, index usage
- Maintenance: autovacuum workers and progress
- Backup/recovery: archiver and replay positions
- Storage footprint: largest relations
- Extensions and pending restart-required settings

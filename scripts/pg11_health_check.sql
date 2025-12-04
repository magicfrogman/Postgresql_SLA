\pset pager off
\pset tuples_only off
\pset border 2
\timing off

\echo '== Instance metadata =='
SELECT
    version() AS server_version,
    pg_postmaster_start_time() AS postmaster_start_time,
    pg_is_in_recovery() AS is_in_recovery,
    current_setting('server_version_num') AS server_version_num,
    current_setting('data_directory') AS data_directory,
    current_setting('cluster_name') AS cluster_name,
    inet_client_addr() AS client_addr,
    inet_server_addr() AS server_addr;

\echo '\n== Connection summary =='
SELECT
    count(*) FILTER (WHERE state = 'active') AS active,
    count(*) FILTER (WHERE state = 'idle') AS idle,
    count(*) FILTER (WHERE state = 'idle in transaction') AS idle_in_xact,
    count(*) FILTER (WHERE wait_event_type IS NOT NULL) AS waiting,
    count(*) AS total,
    max(extract(epoch FROM (clock_timestamp() - xact_start))) AS oldest_xact_seconds,
    max(extract(epoch FROM (clock_timestamp() - query_start))) AS oldest_query_seconds
FROM pg_stat_activity
WHERE backend_type = 'client backend';

\echo '\n== Longest running queries (top 5) =='
SELECT
    pid,
    usename,
    datname,
    state,
    wait_event_type,
    wait_event,
    now() - query_start AS query_duration,
    query
FROM pg_stat_activity
WHERE backend_type = 'client backend'
ORDER BY query_start ASC
LIMIT 5;

\echo '\n== Blocking chains =='
SELECT
    bl.pid AS blocked_pid,
    bl.usename AS blocked_user,
    bl.datname AS blocked_db,
    now() - bl.query_start AS blocked_duration,
    bl.query AS blocked_query,
    unnest(pg_blocking_pids(bl.pid)) AS blocking_pid
FROM pg_stat_activity bl
WHERE cardinality(pg_blocking_pids(bl.pid)) > 0
ORDER BY blocked_duration DESC;

\echo '\n== Key settings =='
SELECT name, setting, unit, context, source
FROM pg_settings
WHERE name IN (
    'max_connections',
    'superuser_reserved_connections',
    'shared_buffers',
    'work_mem',
    'maintenance_work_mem',
    'effective_cache_size',
    'max_wal_size',
    'checkpoint_timeout',
    'wal_level',
    'archive_mode',
    'archive_command',
    'max_worker_processes',
    'max_parallel_workers',
    'max_parallel_workers_per_gather'
)
ORDER BY name;

\echo '\n== Replication status (primary) =='
SELECT
    pid,
    application_name,
    state,
    sync_state,
    write_lsn,
    flush_lsn,
    replay_lsn,
    write_lag,
    flush_lag,
    replay_lag,
    state_change
FROM pg_stat_replication
ORDER BY pid;

\echo '\n== Replication status (standby) =='
SELECT
    status,
    receive_start_lsn,
    received_lsn,
    latest_end_lsn,
    latest_end_time,
    slot_name,
    sender_host,
    sender_port,
    conninfo
FROM pg_stat_wal_receiver;

\echo '\n== Replication slots =='
SELECT
    slot_name,
    slot_type,
    active,
    restart_lsn,
    confirmed_flush_lsn,
    pg_wal_lsn_diff(pg_current_wal_lsn(), restart_lsn) AS retained_bytes
FROM pg_replication_slots
ORDER BY slot_name;

\echo '\n== WAL metrics =='
SELECT
    pg_current_wal_lsn() AS current_wal_lsn,
    pg_last_wal_receive_lsn() AS last_receive_lsn,
    pg_last_wal_replay_lsn() AS last_replay_lsn,
    pg_wal_lsn_diff(pg_current_wal_lsn(), pg_last_wal_replay_lsn()) AS current_replay_lag_bytes,
    checkpoints_timed,
    checkpoints_req,
    checkpoint_write_time,
    checkpoint_sync_time,
    buffers_checkpoint,
    buffers_clean,
    maxwritten_clean,
    buffers_backend,
    buffers_backend_fsync,
    buffers_alloc,
    stats_reset
FROM pg_stat_bgwriter;

\echo '\n== WAL archiver =='
SELECT
    archived_count,
    last_archived_wal,
    last_archived_time,
    failed_count,
    last_failed_wal,
    last_failed_time,
    stats_reset
FROM pg_stat_archiver;

\echo '\n== Autovacuum activity =='
SELECT
    relid::regclass AS relation,
    phase,
    heap_blks_total,
    heap_blks_scanned,
    heap_blks_vacuumed,
    index_vacuum_count,
    max_dead_tuples,
    num_dead_tuples
FROM pg_stat_progress_vacuum
ORDER BY relid::regclass::text;

\echo '\n== Table bloat indicators =='
SELECT
    schemaname,
    relname,
    n_live_tup,
    n_dead_tup,
    vacuum_count,
    autovacuum_count,
    last_vacuum,
    last_autovacuum,
    last_analyze,
    last_autoanalyze
FROM pg_stat_user_tables
ORDER BY n_dead_tup DESC
LIMIT 20;

\echo '\n== Index usage =='
SELECT
    schemaname,
    relname,
    indexrelname,
    idx_scan,
    idx_tup_read,
    idx_tup_fetch
FROM pg_stat_user_indexes
ORDER BY idx_scan ASC
LIMIT 20;

\echo '\n== Database sizes =='
SELECT
    datname,
    pg_size_pretty(pg_database_size(oid)) AS size,
    numbackends,
    xact_commit,
    xact_rollback,
    blks_hit,
    blks_read
FROM pg_stat_database
ORDER BY pg_database_size(oid) DESC;

\echo '\n== Largest relations =='
SELECT
    schemaname,
    relname,
    pg_size_pretty(pg_relation_size(relid)) AS size,
    relkind
FROM pg_catalog.pg_statio_user_tables
ORDER BY pg_relation_size(relid) DESC
LIMIT 25;

\echo '\n== Settings requiring restart =='
SELECT name, setting, unit, context, source, pending_restart
FROM pg_settings
WHERE pending_restart;

\echo '\n== Extensions =='
SELECT extname, extversion, extnamespace::regnamespace AS schema
FROM pg_extension
ORDER BY extname;

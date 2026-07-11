-- Run each statement separately against ClickHouse's HTTP interface — it
-- doesn't allow multi-statement requests in a single call, e.g.:
--   curl http://localhost:8123/ --data "$(sed -n '3,3p' schema.sql)"
--   curl http://localhost:8123/ --data "$(sed -n '5,17p' schema.sql)"

CREATE DATABASE IF NOT EXISTS event_cloud_analytics;

CREATE TABLE IF NOT EXISTS event_cloud_analytics.analytics_events
(
    event_type       LowCardinality(String),
    session_id       String,
    page             String,
    occurred_at      DateTime64(3),
    button           Nullable(String),
    scroll_percent   Nullable(UInt8),
    duration_seconds Nullable(UInt32),
    event_id         Nullable(UInt32),
    status           Nullable(String),
    seats_available  Nullable(UInt16),
    raw              String
)
ENGINE = MergeTree()
ORDER BY (event_type, occurred_at);

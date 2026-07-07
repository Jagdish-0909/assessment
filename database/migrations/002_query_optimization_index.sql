-- Migration 002: Index for city + created_at aggregation query
--
-- Target query:
--   SELECT org_id, status, COUNT(*), SUM(amount)
--   FROM hotel_bookings
--   WHERE city = 'delhi'
--     AND created_at >= NOW() - INTERVAL '30 days'
--   GROUP BY org_id, status;
--
-- Index choice: composite B-tree on (city, created_at) with INCLUDE columns
-- for org_id, status, and amount. PostgreSQL can satisfy the WHERE clause via
-- the leading columns and perform index-only scans for the GROUP BY aggregation,
-- avoiding heap lookups on large tables.

CREATE INDEX IF NOT EXISTS idx_hotel_bookings_city_created_at_covering
ON hotel_bookings (city, created_at)
INCLUDE (org_id, status, amount);

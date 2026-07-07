-- Query optimization verification for hotel_bookings aggregation
-- Run: docker compose exec postgres psql -U appuser -d appdb -f /queries/optimization_examples.sql

EXPLAIN ANALYZE
SELECT org_id, status, COUNT(*), SUM(amount)
FROM hotel_bookings
WHERE city = 'delhi'
  AND created_at >= NOW() - INTERVAL '30 days'
GROUP BY org_id, status;

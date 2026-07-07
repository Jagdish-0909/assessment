-- Seed 100+ hotel bookings across multiple orgs, cities, and statuses
-- plus booking events for a subset of bookings.

WITH orgs AS (
    SELECT unnest(ARRAY[
        'a1000000-0000-4000-8000-000000000001'::uuid,
        'a1000000-0000-4000-8000-000000000002'::uuid,
        'a1000000-0000-4000-8000-000000000003'::uuid,
        'a1000000-0000-4000-8000-000000000004'::uuid,
        'a1000000-0000-4000-8000-000000000005'::uuid
    ]) AS org_id
),
cities AS (
    SELECT unnest(ARRAY[
        'delhi', 'mumbai', 'bangalore', 'chennai',
        'kolkata', 'hyderabad', 'pune', 'jaipur'
    ]) AS city
),
statuses AS (
    SELECT unnest(ARRAY[
        'confirmed', 'pending', 'cancelled', 'completed', 'no_show'
    ]) AS status
),
generated_bookings AS (
    INSERT INTO hotel_bookings (
        id, org_id, hotel_id, city, checkin_date, checkout_date, amount, status, created_at
    )
    SELECT
        gen_random_uuid(),
        (SELECT org_id FROM orgs OFFSET (i % 5) LIMIT 1),
        'hotel_' || LPAD((i % 25 + 1)::text, 3, '0'),
        (SELECT city FROM cities OFFSET (i % 8) LIMIT 1),
        (CURRENT_DATE - ((i % 60) + 5))::date,
        (CURRENT_DATE - ((i % 60) + 5) + ((i % 5) + 1))::date,
        ROUND((50 + (i % 450) + (random() * 100))::numeric, 2),
        (SELECT status FROM statuses OFFSET (i % 5) LIMIT 1),
        NOW() - ((i % 90) || ' days')::interval - ((i % 24) || ' hours')::interval
    FROM generate_series(1, 120) AS i
    RETURNING id, status, created_at
)
INSERT INTO booking_events (booking_id, event_type, payload, created_at)
SELECT
    gb.id,
    evt.event_type,
    evt.payload,
    gb.created_at + evt.offset_interval
FROM generated_bookings gb
CROSS JOIN LATERAL (
    VALUES
        ('booking_created', '{"source": "web"}'::jsonb, '0 minutes'::interval),
        ('payment_initiated', '{"method": "card"}'::jsonb, '5 minutes'::interval),
        ('status_updated', jsonb_build_object('to_status', gb.status), '15 minutes'::interval)
) AS evt(event_type, payload, offset_interval)
WHERE random() < 0.7;

-- Additional one-off events for confirmed/completed bookings
INSERT INTO booking_events (booking_id, event_type, payload, created_at)
SELECT
    hb.id,
    'checkin_reminder_sent',
    jsonb_build_object('channel', 'email'),
    hb.created_at + INTERVAL '1 day'
FROM hotel_bookings hb
WHERE hb.status IN ('confirmed', 'completed')
  AND random() < 0.5;

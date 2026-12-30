-- Seed data for local development and testing.
-- Run once against an empty database initialized with sql/schema.sql.
-- Target counts: 100 users, 1 event, 20 seats, 0 bookings.

-- 1. Insert 1 event
INSERT INTO events (title, description, event_time)
VALUES (
    'SeatLock Concert',
    'Event for concurrency testing',
    CURRENT_TIMESTAMP + INTERVAL '7 days'
);

-- 2. Insert 100 users ('User 1' .. 'User 100')
INSERT INTO users (name, email)
SELECT
    'User ' || g,
    'user' || g || '@test.com'
FROM generate_series(1, 100) AS g;

-- 3. Insert 20 seats ('A1' .. 'A20') linked to the seeded event
INSERT INTO seats (event_id, seat_label, status)
SELECT
    (SELECT id FROM events WHERE title = 'SeatLock Concert'),
    'A' || g,
    'available'
FROM generate_series(1, 20) AS g;

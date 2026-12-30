-- Users table
CREATE TABLE IF NOT EXISTS users (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Events table (example completed pattern)
CREATE TABLE IF NOT EXISTS events (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    title VARCHAR(100) NOT NULL,
    description TEXT NOT NULL DEFAULT '',
    event_time TIMESTAMPTZ NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Seats table (assisted fix)
CREATE TABLE IF NOT EXISTS seats (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    event_id INTEGER NOT NULL REFERENCES events(id),
    seat_label VARCHAR(10) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'available'
        CHECK (status IN ('available', 'held', 'booked')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (event_id, seat_label)
);

-- Bookings table (TODO: design this following the pattern above)
CREATE TABLE IF NOT EXISTS bookings (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    -- TODO: reference which user made the booking (user_id -> users(id))
    -- TODO: reference which seat is booked (seat_id -> seats(id))
    -- TODO: decide booking status (e.g., held / confirmed / cancelled) + CHECK
    -- TODO: decide how the DB prevents two confirmed bookings for the same seat
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
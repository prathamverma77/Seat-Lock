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

-- Seats table (starter with one foreign key — finish the TODOs)
CREATE TABLE IF NOT EXISTS seats (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    event_id INTEGER NOT NULL REFERENCES events(id),
    -- TODO: add a seat label/number (e.g., 'A1') and decide its type + NOT NULL
    seat_label VARCHAR(10) NOT NULL,
    -- TODO: add a status column and constrain allowed values (CHECK vs ENUM)
    status VARCHAR(10) ENUM('booked', 'available', 'held') NOT NULL
    -- TODO: prevent duplicate seat labels within the same event (UNIQUE)
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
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
# SeatLock

A high-concurrency ticket reservation engine built as a hands-on database engineering project focused on PostgreSQL, transactions, locking, isolation levels, and backend correctness.

> **Status:** Initial setup — application code, setup steps, and verified benchmark results are not yet added.

## Core Guarantees (Target Invariants)

- A show-seat can have at most one confirmed booking, enforced by PostgreSQL constraints and transactional state changes.
- Multi-seat reservations and confirmations are all-or-nothing.
- Reservations enforce ownership and expiry; expired or cancelled holds cannot be confirmed.
- Confirmation retries with the same idempotency key and payload return the same logical booking; mismatched payloads are rejected.
- Expiration and confirmation cannot both succeed on the same reservation.
- PostgreSQL is the sole source of truth for seat ownership (any cache is advisory only).

## Planned Tech Stack

- **Backend:** Python, FastAPI
- **Database:** PostgreSQL, Psycopg 3 (`psycopg_pool`), raw parameterized SQL & versioned migrations (no ORM)
- **Testing & Tooling:** pytest, k6, Docker Compose, `psql` / DBeaver
- **Optional:** Redis (advisory availability cache, only after baseline measurements)

## Architecture

```text
k6 / API client -> FastAPI -> service logic -> Psycopg pool -> PostgreSQL
                                              expiry worker -> PostgreSQL
                               optional availability cache -> Redis
```

## Scope & Limitations

- Local, disposable development environment — not a production ticketing platform.
- Simulated user identities and payment outcomes (no real auth or payment gateway).
- Modular monolith with no elaborate frontend or microservices.
- Load tests are used as supporting evidence alongside database constraints and transactional reasoning, not as a formal proof of correctness.

## Docs

- [ROADMAP.md](./ROADMAP.md) — phased curriculum, experiments, and completion gates
- [AGENTS.md](./AGENTS.md) — engineering guardrails and mentoring guidelines

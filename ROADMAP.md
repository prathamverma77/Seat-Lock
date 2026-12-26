# SeatLock — Database Engineering Roadmap

## 1. Purpose and scope

Build a local, high-concurrency ticket reservation engine rather than a complete ticket-selling application. Learn database engineering through controlled experiments, intentional failures and measured improvements.

Target: 28 days, 1.5–2 hours/day (42–56 hours). These are estimates, not deadlines. Extend a phase if its learning gate is unmet. Prioritize correctness and understanding over optional features.

Learning allocation: approximately 80% database modelling, constraints, transactions, isolation, MVCC, locking, deadlocks, indexing and pooling; 20% load testing, background jobs and reservation expiry.

### Stack

Python + FastAPI; PostgreSQL (pin a supported major version); Psycopg 3 and psycopg_pool; raw parameterized SQL and versioned SQL migrations; pytest; k6; Docker Compose; psql or DBeaver; Git. Redis is optional in Phase 6. Use a local disposable database and simulated user identities/payment outcomes. No ORM, real payment gateway, elaborate frontend, microservices or production deployment requirement.

### Architecture

```text
k6 / API client → FastAPI → service logic → Psycopg pool → PostgreSQL
                                          expiry worker → PostgreSQL
                           optional availability cache → Redis
```

Candidate entities: users, shows, seats, show_seats, reservations, bookings, and association tables for multi-seat operations if needed. These are starting points, not a finished schema. The developer designs relationships and constraints.

### Correctness invariants

- A physical seat can be sold independently for different shows, but a show-seat can have at most one confirmed booking.
- A reservation belongs to its owner; expired or cancelled reservations cannot be confirmed.
- Multi-seat reservations and confirmations are atomic: all requested seats or none.
- A duplicate confirmation with the same idempotency key and payload cannot create another logical booking. Reusing a key with a different payload is rejected.
- Expiry and confirmation cannot both successfully transition the same reservation.
- A failed transaction leaves no partial committed booking. A lost response after commit is handled by idempotent retry, not by assuming rollback.
- Cached availability is advisory; PostgreSQL decides whether a write succeeds.

## 2. Working method

Follow AGENTS.md. Start each session with the current task and a prediction. Spend roughly 15–25 minutes studying, 50–75 minutes implementing or experimenting, and 15–20 minutes verifying and documenting. Adjust as necessary. Record actual observations, not expected results disguised as measurements.

Keep a Git checkpoint at each phase. Maintain PROGRESS.md, LEARNING.md and DECISIONS.md as described in AGENTS.md. Use isolated experimental schemas or databases for deliberately broken implementations. Do not merge unsafe paths into the final booking engine.

## Phase 0 — SQL and environment preparation (Days 1–2)

### Objectives

Become comfortable with direct SQL and the local development environment. Understand basic relational constraints before building APIs.

### Day 1: Environment and SQL basics

- Set up Docker Compose with PostgreSQL, a persistent volume and local-only credentials. Create a Python virtual environment and install FastAPI, Psycopg and pytest.
- Connect using psql and a Python script; verify a simple query. Learn connection, cursor, transaction and autocommit basics.
- Practice CREATE TABLE, INSERT, SELECT, UPDATE, DELETE, WHERE, ORDER BY and LIMIT.
- Learn parameter binding and why interpolating user input into SQL is unsafe.

### Day 2: Relationships and constraints

- Study primary keys, foreign keys, UNIQUE, NOT NULL, CHECK, data types, NULL semantics and basic normalization.
- Create two related practice tables; execute INNER JOIN, LEFT JOIN, GROUP BY and COUNT.
- Deliberately violate each constraint. Observe the error and transaction state; recover with rollback where required.
- Compare application validation with database enforcement.

### Gate

Create related tables and write joins and parameterized queries independently. Explain why constraints matter even when the API validates input. Demonstrate local connectivity and a reproducible setup.

## Phase 1 — Modelling and naive booking (Days 3–5)

### Day 3: Domain modelling

- Draw the relationships between shows, physical seats, per-show inventory, users and bookings.
- Decide identifiers, cardinalities, constraints, timestamp types and status representation. Explain why physical seat ID alone is insufficient for booking uniqueness.
- Write initial SQL migrations and seed 20 seats for a show and 100 simulated users. Include a second show to test inventory independence.

### Day 4: Minimal API

- Build GET /shows, GET /shows/{id}/seats, POST /bookings and GET /bookings/{id}.
- Use parameterized SQL, basic request validation and explicit connection lifecycle.
- Implement a deliberately naive check-then-write booking flow in an isolated experiment. Do not disable final-engine constraints to make it fail.

### Day 5: Baseline tests

- Test a valid booking, nonexistent seat, repeated booking, and same physical seat in different shows.
- Create an isolated unsafe variant that can demonstrate duplicate success or inconsistent ownership. Document exactly which protection is absent.
- Establish a reset/seed command and record baseline behavior.

### Gate

Explain the schema and invariants. Demonstrate single-user booking and identify the potentially unsafe gap in the naive flow without yet implementing the concurrency fix.

## Phase 2 — Race conditions and transactions (Days 6–9)

### Day 6: Reproduce a race

- Learn concurrent execution, interleaving, check-then-act and lost updates.
- Use two independent database connections and a synchronization barrier or controlled manual interleaving to reproduce the issue deterministically.
- Introduce k6 with a small concurrent workload, then target one seat with 100 virtual users. Distinguish concurrent users from simultaneous requests and requests per second.

### Day 7: ACID and rollback

- Study atomicity, consistency, isolation and durability in PostgreSQL. Distinguish application invariants from database guarantees.
- Execute a multi-statement transaction and deliberately fail the second write. Verify rollback of the first write.
- Compare autocommit with explicit transaction boundaries. Inspect the behavior of an aborted transaction.

### Day 8: Transactions are not magic

- Repeat the naive check-then-write flow inside transactions at default isolation.
- Predict whether both transactions can read the same available state. Observe actual outcomes with and without a uniqueness constraint in isolated experiments.
- Distinguish duplicate rows, lost updates and two successful responses reporting inconsistent ownership.

### Day 9: Verification

- Add regression tests for the observed race and partial-write failure. Check committed database state as well as HTTP responses.
- Document interleavings, transaction boundaries and actual observations.

### Gate

Reproduce a race deterministically, explain ACID with project examples and explain why BEGIN/COMMIT alone may not prevent a check-then-act race. Demonstrate rollback and distinguish a failed transaction from a lost response after commit.

## Phase 3 — Isolation levels and MVCC (Days 10–13)

Use two psql sessions or independent connections. For each experiment, record setup, exact statement order, prediction, observed result and explanation. Reset data between experiments.

### Day 10: Read Committed and dirty reads

- Study snapshots and visibility of committed versus uncommitted data.
- Attempt a dirty read at Read Uncommitted; PostgreSQL treats it as Read Committed.
- Reproduce a non-repeatable read at Read Committed by committing an update in another session between reads.

### Day 11: Repeatable Read and phantoms

- Repeat the read experiment at Repeatable Read and observe snapshot stability.
- Insert a row matching a previously executed predicate in another transaction. Compare results under Read Committed and Repeatable Read.
- PostgreSQL Repeatable Read prevents phantom reads but can still permit serialization anomalies.

### Day 12: MVCC and write skew

- Study row versions, snapshots, transaction visibility, dead tuples and the role of VACUUM at a conceptual level.
- Create a small shared-rule experiment (for example, at least one of two seats must remain available) in which concurrent transactions update different rows.
- Observe write skew under Repeatable Read. Distinguish it from two transactions updating the same row, which may produce a serialization failure.

### Day 13: Serializable

- Repeat the shared-rule experiment under Serializable isolation. Observe serialization failures and study SQLSTATE 40001.
- Learn why the entire transaction must be retried with a fresh snapshot, not just the failed statement.
- Compare all four standard isolation levels in a table of PostgreSQL-specific observations.

### Gate

Predict dirty-read, non-repeatable-read, phantom and write-skew outcomes in PostgreSQL. Explain MVCC without equating it to locking. Explain why Serializable may require retries and why it is not automatically the fastest or best choice.

## Phase 4 — Concurrency control and deadlocks (Days 14–18)

Implement comparable experimental strategies against equivalent workloads and correctness requirements. Keep a database uniqueness constraint as a final defense in safe variants. Return success only after commit.

### Day 14: Atomic conditional update

- Study conditional writes and affected-row counts / RETURNING.
- Design a single-statement state transition that succeeds only for an available seat, then include the associated booking write in the same transaction.
- Test competing requests and verify exactly one successful purchase of one available seat.

### Day 15: Pessimistic locking

- Study SELECT FOR UPDATE, row locks, blocking and lock duration.
- Design a transaction that locks the relevant inventory row before checking and changing its state.
- Observe a waiting transaction and inspect pg_locks and pg_stat_activity. Test rollback releasing locks.

### Day 16: Optimistic locking

- Study version-based compare-and-swap and conflict detection.
- Design a versioned update and handle stale versions without overwriting a newer state.
- Compare low-contention and high-contention behavior. Understand that optimistic updates still acquire database locks during writes.

### Day 17: Serializable strategy and retries

- Implement a Serializable variant with bounded whole-transaction retries and backoff/jitter where appropriate.
- Distinguish SQLSTATE 40001, deadlock 40P01, uniqueness violation 23505 and ordinary business conflicts. Do not retry every error indiscriminately.
- Verify retries cannot duplicate logical bookings.

### Day 18: Deadlocks and strategy selection

- Use two transactions acquiring two seat locks in opposite order to deliberately cause a deadlock.
- Observe PostgreSQL aborting one transaction. Inspect lock waits and distinguish deadlocks from ordinary blocking.
- Adopt consistent lock ordering for multi-seat operations and bounded retry handling where appropriate.
- Compare strategies using identical data, workload, pool size and test duration. Record success, business conflicts, unexpected errors, throughput, p95 latency and retry counts.

### Gate

Explain and demonstrate all four strategies, reproduce a deadlock, justify lock ordering and retry behavior, and select a final strategy using correctness and measured trade-offs. Record the decision in DECISIONS.md. No claim of universal superiority based on a single benchmark.

## Phase 5 — Reservation lifecycle and failure handling (Days 19–22)

### Day 19: Temporary holds

- Design AVAILABLE → RESERVED → BOOKED and RESERVED → AVAILABLE on cancellation/expiry.
- Define reservation ownership, expiration timestamp, allowed transitions and authoritative time source. Use PostgreSQL time deliberately; understand transaction-start versus wall-clock time where relevant.
- Add POST /reservations and a confirmation endpoint. Use a configurable hold duration (five minutes normally, short durations for tests).
- Do not keep a transaction or row lock open for the duration of the hold.

### Day 20: Multi-seat atomicity

- Extend reservations and confirmation to multiple seats. Decide how reservation and booking membership is represented.
- Acquire locks consistently or use an equivalent safe strategy. Roll back the entire operation when any requested seat is unavailable.
- Test overlapping groups, repeated seat IDs, nonexistent seats and cross-show requests.

### Day 21: Expiration worker

- Implement a small periodic worker that releases expired holds in bounded batches. Study safe worker concurrency and optionally SKIP LOCKED for claiming batches.
- Make expiration idempotent. Ensure stale reservations cannot be confirmed even when the worker is delayed.
- Race the worker against confirmation and cancellation; verify only a valid transition commits. Test two workers and worker interruption.

### Day 22: Idempotency and simulated payment

- Simulate payment success/failure without external payment integration. Do not hold transactions open across simulated external calls.
- Define idempotency key scope, request fingerprint, stored outcome and concurrent duplicate handling. Reject mismatched payload reuse.
- Test duplicate confirmation, expiry boundary, failure before commit and lost response after commit. Document limitations of simulated payment; real external payment reconciliation is out of scope.

### Gate

Demonstrate atomic multi-seat operations, valid ownership/expiry checks, idempotent confirmation and worker behavior under races. Verify committed database state after every failure test. Explain why the expiry worker is not the only correctness mechanism.

## Phase 6 — Database performance engineering (Days 23–26)

### Day 23: Data volume and baseline

- Generate hundreds of thousands of show-seat inventory rows across many shows (scale down if hardware requires it). Use realistic distributions of available, reserved and booked seats.
- Identify hot queries: availability by show, reservation lookup, expiry scan and booking lookup.
- Run ANALYZE after seeding. Record baseline plans and timings using EXPLAIN (ANALYZE, BUFFERS). Remember ANALYZE executes the statement; use safe read queries or disposable transaction experiments for writes.

### Day 24: Index engineering

- Study B-tree indexes, composite column order, selectivity, sequential scans, index scans and bitmap scans.
- Design candidate indexes from actual query predicates; consider partial indexes for appropriate stable predicates.
- Compare plans, estimated vs actual rows, buffers, execution time, index size and write overhead. Do not assume an index scan is always better.

### Day 25: Connection pooling

- Study connection creation cost, pool acquisition, transaction cleanup, pool exhaustion and PostgreSQL connection limits.
- Configure psycopg_pool and ensure connections are returned safely after errors. Account for total connections across API processes and workers.
- Compare a small set of pool sizes under identical workloads. Measure acquisition waits, latency, throughput and errors. Avoid blocking synchronous DB calls directly inside async routes; use a consistent sync or async execution model.

### Day 26: Optional Redis and optimization review

- First determine whether availability reads are an actual bottleneck. If not, skip Redis and deepen query-plan or pool experiments.
- If justified, cache advisory availability with a TTL and invalidation strategy. Test stale cache, Redis outage and concurrent booking; database correctness must remain unchanged.
- Repeat baseline benchmarks and document measured improvements and costs. Note warm/cold cache conditions and hardware limitations.

### Gate

Read and explain an actual execution plan, justify indexes with evidence, explain pooling and contention, and show a reproducible before/after comparison. Redis is not required to pass.

## Phase 7 — Final stress tests and documentation (Days 27–28)

### Day 27: Correctness and load suite

| Scenario | Expected invariant |
|---|---|
| 100 users target one available seat | Exactly one committed purchase if requests are valid and at least one completes |
| 100 users compete for 20 seats | At most 20 distinct confirmed seats; no duplicate ownership |
| 1,000 requests target limited inventory | No double booking or invalid state |
| Concurrent duplicate confirmation | One logical booking and consistent idempotent outcome |
| Overlapping multi-seat groups | Each operation commits all requested seats or none |
| Expiry versus confirmation | Only a valid state transition commits |
| Worker interruption/restart | Expired holds remain unconfirmable; cleanup can resume |
| API failure before commit | No partial committed booking |
| Response lost after commit | Retry returns existing logical outcome |
| Stale cache (if used) | Database rejects invalid purchase |

Run deterministic integration tests against real PostgreSQL plus k6 load tests. Reset data between runs, warm up consistently, repeat trials, and check database invariants after each run. Record p50/p95/p99 latency, throughput, business conflicts, unexpected errors, retries and duplicate count. Separate expected sold-out responses from server failures. Do not claim that passing stress tests mathematically proves correctness; explain the database constraints and transaction reasoning as well.

### Day 28: Documentation and final review

- Write README.md with setup, architecture, schema overview, concurrency strategies, actual benchmark results, correctness guarantees and limitations.
- Include reproducible commands, workload definitions, machine/database configuration and experiment notes.
- Review LEARNING.md and DECISIONS.md. Explain each major choice without reading code.
- Prepare a five-minute interview walkthrough: naive race → isolation → concurrency strategy → expiry race → performance evidence.
- Add to resume/portfolio only with verified claims. A GitHub repository is sufficient; deployment is optional.

### Final gate

The engine passes the correctness suite, benchmark results are reproducible, and the developer can explain the key mechanisms and trade-offs independently. Unresolved issues must be documented, not hidden.

## 3. Benchmark record template

| Strategy | Workload | p95 | Throughput | Business conflicts | Unexpected errors | Retries | Duplicate bookings |
|---|---|---|---|---|---|---|---|
| Naive (isolated) | TBD | TBD | TBD | TBD | TBD | TBD | TBD |
| Atomic update | TBD | TBD | TBD | TBD | TBD | TBD | TBD |
| Pessimistic | TBD | TBD | TBD | TBD | TBD | TBD | TBD |
| Optimistic | TBD | TBD | TBD | TBD | TBD | TBD | TBD |
| Serializable | TBD | TBD | TBD | TBD | TBD | TBD | TBD |

## 4. Final self-assessment questions

1. Why is a separate availability check and update unsafe?
2. What does each ACID property mean in this engine?
3. What does a PostgreSQL Read Committed snapshot cover?
4. How does MVCC differ from row locking?
5. Why can Repeatable Read still permit write skew?
6. When would atomic conditional updates be preferable to explicit row locks?
7. What makes optimistic concurrency optimistic?
8. How do deadlocks differ from ordinary lock waits?
9. Which errors require whole-transaction retries, and why?
10. How do you prevent a reservation from being confirmed after expiry?
11. What happens if a successful commit is followed by a lost HTTP response?
12. Why does a larger connection pool sometimes reduce performance?
13. Why might PostgreSQL choose a sequential scan despite an index?
14. Why is Redis not the authority for seat ownership?
15. Which guarantees come from constraints, which from transactions, and which are merely supported by test evidence?

## 5. Primary study references

- PostgreSQL documentation: https://www.postgresql.org/docs/current/ (use the matching version for the installed database; focus on constraints, concurrency control, indexes, EXPLAIN and monitoring).
- Psycopg 3 documentation: https://www.psycopg.org/psycopg3/docs/
- FastAPI documentation: https://fastapi.tiangolo.com/
- pytest documentation: https://docs.pytest.org/
- k6 documentation: https://grafana.com/docs/k6/latest/

Read only the relevant sections for the current phase. Avoid turning the project into a marathon of unrelated tutorials.

---
status: Accepted
owner: "MykhailoYarushevskyi"
reviewers: ["Tech Lead"]
updated_at: "2026-12-16"
feature_size: "S"
ticket: "roadmap step 4 — estimate-view"
---

# 0001 — Read all Doses in one watched stream and calculate the estimate in memory

- **Status:** Accepted
- **Date:** 2026-12-16
- **Deciders:** MykhailoYarushevskyi (owner) with Claude during the `design` pass

## Context

The estimate needs every Dose of every Medicine at once: one Remaining amount per Medicine at the Chosen moment (AC-01, AC-02), and whether any Dose has been logged at all, whatever the moment (AC-05b). The shipped `DoseRepository` (`lib/features/doses/domain/dose_repository.dart`) can only watch the Doses of one Medicine. The Chosen moment changes often: every minute while "now" is selected (AC-04) and on every pick (AC-07). Whatever we read must also fail as a whole: if the records of even one Medicine cannot be read, the estimate shows no amounts at all (AC-06). This decision changes the interface of the shipped `doses` feature that `estimate` depends on, so it is seen by two modules (sad.md §4, choice 1).

## Decision drivers

- Time to show the estimate: ≤ 200 ms for 20 Medicines and 10,000 Doses in total, from the tap that opens the estimate or picks a new moment to the first frame showing every amount (spec §6).
- Freshness: while "now" is selected, the moment used is never more than 60 s behind the phone's clock, and a change made elsewhere shows on the first frame after coming back (spec §6, AC-04, AC-12 – AC-14).
- No partial amounts: one unreadable Medicine means no amounts at all (AC-06).
- The "log your first Dose" prompt depends only on whether any Dose exists, not on the Chosen moment (AC-05b).
- A table is read only through its own feature's `data/` repository, and drift streams are exposed as `StreamProvider`s (CLAUDE.md; dose-log §8).

## Considered options

1. **One stream of all Doses, calculated in memory.** Add `DoseRepository.watchAll()`, one drift `watch` query over the whole `doses` table. `estimate` combines it with the existing Medicines stream, groups the Doses by Medicine and evaluates the formula in Dart for the current moment.
2. **Filter by the Chosen moment in SQL.** Add `DoseRepository.watchUpTo(moment)`, which returns only the Doses taken at or before the moment, and calculate over those.
3. **One stream per Medicine.** Reuse the shipped `doseHistoryProvider(medicineId)` for each row and change nothing in `doses`.

## Decision outcome

**Chosen:** option 1, one stream of all Doses with the calculation in memory. A new moment, whether from a pick or the minute tick, then needs no database round trip, only an in-memory pass over at most 10,000 Doses. That keeps the 200 ms budget for picks and makes the minute tick cheap. A single query either delivers every Doses row or fails, and the estimate combines it with the Medicines stream into one `AsyncValue`, so an error anywhere leaves no amounts to show (AC-06). The AC-05b prompt is answered by the same list being non-empty. Option 2 re-queries the database on every pick and every minute, and still needs a second, moment-independent query for AC-05b. Option 3 has up to 20 streams that load and fail separately, which is exactly the partial state AC-06 forbids, and its set of streams has to be rebuilt whenever a Medicine is added or deleted.

## Consequences

**Positive**
- Picking a moment and the "now" tick are pure recalculations, with no I/O.
- AC-06 holds by construction: one Doses query, one Medicines query, one combined result.
- drift re-emits the stream after every Dose insert, correction or deletion, and after a Medicine deletion through the cascade (DL-0001), so a change made on another screen is already in the stream when the Medicine taker comes back (AC-12 – AC-14).
- No schema change. A full read of `doses` needs no new index.

**Negative**
- Opening the estimate reads and maps every Dose (up to 10,000 rows) before the first frame. This is the part of the 200 ms budget most at risk on an older phone (sad.md §11).
- Every emission re-reads the whole table, even after a one-row change. At 10,000 rows this is acceptable. It would not be at 100 times that.
- The shipped `doses` feature changes: a new method on `DoseRepository` and in `DriftDoseRepository`, with a repository test.

**Neutral**
- If the profile-mode test misses 200 ms, the fallback stays inside this decision: select only the three columns the maths needs (`medicine_id`, `amount_mg`, `taken_at`) and skip the entity mapping. Switching to option 2 later would touch only `estimate`'s provider and one repository method. It is a few hours of work.

## Links

- Spec: [[../spec.md]] AC-01, AC-02, AC-04 – AC-06, AC-12 – AC-14, §6
- SAD: [[../sad.md]] §4 (choice 1), §5, §7, §11
- Related ADR: [[0002-compute-remaining-amounts-in-double-precision-hours]]; dose-log [[../../dose-log/adr/0001-delete-doses-with-their-medicine-by-a-foreign-key-cascade]] (the cascade that makes the stream re-emit)

---
id: T2
title: "Add the local-minute helper: local date and time to a UTC minute and back, with the AC-02 clock-change rules"
layer: "domain"
deps: []
blocks: ["T9"]
acs: ["AC-02", "AC-06b"]
files_hint: ["lib/core/time/local_minute.dart", "test/core/time/local_minute_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "M"
context_budget: "S"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-12; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T2 — Add the local-minute helper: local date and time to a UTC minute and back, with the AC-02 clock-change rules

## Place in the sequence

- **Blocked by:** nothing · **Blocks:** T9 — Build SCR-03 Dose history, route it, and open it by tapping a Medicine on SCR-01 · **Wave:** 1 (can start immediately).
- **Lane:** own lane.

## Why (user story)

> **As a** Medicine taker
> **I want** to record each Dose I take (which Medicine, the amount in mg, the date and time), as many times as I take it
> **So that** every intake counts towards my later estimates
>
> — `spec.md §4, US-01, verbatim` · full text: [spec.md](../spec.md)

This task turns the date and time the Medicine taker keeps or picks into the one UTC minute that is stored, and back for display.

## Inlined context

> Time: A Dose's taken-at is a UTC instant truncated to the minute. The form's default is the `clockProvider` reading when the form opens, truncated (AC-02). At save, taken-at must not be after the `clockProvider` reading. Local date and time are converted to UTC only in `presentation/`, through one pure-Dart helper (`lib/core/time/local_minute.dart`): a repeated local time (clocks go back) is taken as its **first** occurrence, and a skipped local time (clocks go forward) moves **one hour later** (AC-02). Display converts back to the phone's current time zone (AC-06b)
>
> — `sad.md §8, «Time», verbatim` · full text: [sad.md](../sad.md)

> Risk: Dart's local `DateTime` constructor resolves repeated and skipped local times in a platform-dependent way. Mitigation: One pure-Dart helper (`lib/core/time/local_minute.dart`) checks both cases explicitly instead of trusting the constructor. Its DST unit tests cover 03:30 on the spring-forward day and 03:30 on the fall-back day. They check the host's time zone themselves and skip with a stated reason when it has no matching transition, so plain `flutter test` stays green anywhere. Before release they are run with a pinned zone: `TZ=Europe/Kyiv flutter test test/core/time/`
>
> — `sad.md §11, DST risk row, abridged` · full text: [sad.md](../sad.md)

> **Hard rule:** Every instant is stored as **UTC**; convert to local time only at the UI boundary (display, input).
> Domain code never calls `DateTime.now()` — it reads `clockProvider`; tests use `FixedClock`.
>
> — `CLAUDE.md, «IDs and time», verbatim` · full text: [CLAUDE.md](../../../../CLAUDE.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes.

## API contract

Internal — no API surface. Pure-Dart functions: `DateTime truncateToMinute(DateTime instant)` (UTC in, UTC out, seconds and sub-seconds dropped) · `DateTime localMinuteToUtc(int year, int month, int day, int hour, int minute)` (the AC-02 rules) · `DateTime utcToLocal(DateTime utc)` (for display).

## Acceptance criteria

### AC-02 (US-01) — happy path (when the Dose was taken)

> **Given** the Medicine taker starts logging a Dose of "Ibuprofen" at 09:41
> **When** they enter the amount and save without changing the date or time
> **Then** the Dose is logged for 09:41 today, even if they save at 09:44: the default is the time the form was opened. Before saving they can instead pick any earlier date and time, to the minute, with no earliest limit, and the Dose is logged for that moment. Every Dose time is kept to the minute, without seconds. A local time that happens twice when the clocks go back is taken as its first occurrence, and a local time skipped when the clocks go forward is moved one hour later (03:30 becomes 04:30), as the phone itself does
>
> — `spec.md §5, AC-02, verbatim` · full text: [spec.md](../spec.md)

### AC-06b (US-02) — happy path (the phone's time zone changes)

> **Given** the Medicine taker logged a Dose of "Ibuprofen" at 08:00 on 1 March while their phone was set to Kyiv time
> **When** they travel, their phone switches to Warsaw time (one hour behind), and they open the Dose history of "Ibuprofen"
> **Then** the Dose is shown at 07:00 on 1 March, because it keeps the real moment it was taken and is shown in the phone's current local time. It is neither moved to 08:00 Warsaw time nor duplicated
>
> — `spec.md §5, AC-06b, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] Write `test/core/time/local_minute_test.dart` first: truncation (`09:41:37.5` → `09:41:00Z`); an ordinary local minute round-trips; the spring-forward 03:30 becomes 04:30; the fall-back 03:30 resolves to its first (earlier UTC) occurrence. Find the host's transitions by scanning the year; `skip:` with a reason when there are none — `test/core/time/`
- [ ] Implement `localMinuteToUtc`: build `DateTime(y, m, d, h, mi)`; if its local wall fields differ from the requested ones, the time was skipped → use the same wall time one hour later; if the instant one hour earlier shows the same wall time, it is repeated → take the earlier one — `lib/core/time/local_minute.dart`
- [ ] Implement `truncateToMinute` and `utcToLocal`; assert UTC in, document the contract
- [ ] Run `TZ=Europe/Kyiv flutter test test/core/time/` and confirm the DST cases ran rather than skipped

## Edge cases

| Case | Behaviour |
|---|---|
| Local time skipped by the clocks going forward (03:30) | stored as 04:30 local that day |
| Local time repeated by the clocks going back (03:30) | stored as the first occurrence |
| Seconds on the clock reading (09:41:37) | dropped: 09:41 |
| Phone moves from Kyiv to Warsaw time | the same UTC instant shows one hour earlier (08:00 → 07:00) |
| Host zone without DST (e.g. UTC in CI) | DST tests skip with a stated reason; the others still run |

## Definition of Done

- [ ] `flutter test test/core/time/` passes on any host
- [ ] `TZ=Europe/Kyiv flutter test test/core/time/` passes with the DST cases executed
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean and `dart format --set-exit-if-changed .` reports 0 changed

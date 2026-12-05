---
status: Living
updated_at: "2026-12-05"
---

# Domain Context — medicine-level-tracker

## Glossary

- Chosen moment — the date and time for which the Medicine taker asks for an estimate. NOT the time a Dose was taken.
- Dose — one intake of a Medicine: an amount in mg taken at a specific date and time. NOT the Medicine itself, and NOT a prescription or a planned schedule.
- Dose history — every Dose logged for one Medicine, listed newest first. NOT a schedule of planned Doses, and NOT the Remaining amount.
- Half-life — the time the body takes to eliminate half of the amount of a Medicine, entered by the Medicine taker (for example from the leaflet). NOT how long the medicine's effect lasts.
- Medicine — a substance the Medicine taker registers once, with a name and a Half-life. NOT a Dose (one intake of it).
- Medicine taker — the single person who uses the app to record their own Medicines and Doses. NOT a clinician or caregiver, who are out of scope.
- Remaining amount — the estimated mg of a Medicine still in the body at the Chosen moment, added up over every Dose taken at or before that moment. NOT a measured blood concentration and NOT dosing advice.

## Invariants

- A Half-life is always a positive duration.
- A Medicine name is unique among the Medicine taker's Medicines, regardless of letter case.
- A Dose amount is always a positive number of mg.
- A Dose can never be logged for a time after the moment it is logged.
- Every Dose belongs to exactly one registered Medicine, so deleting a Medicine deletes its Doses too.
- A Remaining amount only ever counts Doses taken at or before the Chosen moment.

## Out of scope

- Dosing advice — the Remaining amount is for understanding only (idea brief §2, §5).
- Reminders and sharing with a doctor — excluded by the owner (idea brief §5).

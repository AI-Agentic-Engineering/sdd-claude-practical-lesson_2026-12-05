---
status: Draft
owner: "MykhailoYarushevskyi"
updated_at: "2026-12-05"
depth: "easy"
---

# Idea brief — medicine-level-tracker

## 1. Raw idea

> it is a new product. Idea is - to solve uncertancy while people take medicine. At any day that I specify, I need to now how mmuch medicine is snanding in my body.

## 2. Problem

When taking medicine, a person has no idea how much of it is still in their body on a given day (owner-reported). The outcome they want: pick any date and see an estimate of how much of each medicine is still in their body. The number is **for understanding only**: the owner confirmed it will not drive dosing or other decisions (owner decision).

## 3. Users

One user (the owner), tracking **many medicines** at once (owner decision). The user can log **many doses of the same medicine**, and the estimate for a date adds up what is still left from every earlier dose (owner-reported requirement). No other people, caregivers or clinicians in the first version (owner decision).

## 4. Why now

No external trigger or deadline established. The owner describes it as a new product idea; urgency was not discussed.

## 5. Out of scope

- Dosing advice or decisions of any kind: the number is for understanding only (owner decision).
- More than one user, accounts, public distribution (owner decision: one user).
- A built-in drug database: the user enters each medicine's half-life, for example from its leaflet (owner decision).
- Proposed, not yet confirmed: reminders and sharing with a doctor (see §8).

## 6. Risks

1. **The model only approximates real levels (weakest assumption).** A single half-life decay ignores absorption time, dose form, metabolism, kidney or liver function and interactions, so real levels can differ a lot from the estimate. This matters less because the number is for understanding only, but the app should present it clearly as an estimate.
2. **Wrong input gives wrong output.** A mistyped half-life or a missed dose silently skews every estimate after it, and the app has no way to check the input.
3. **Users may act on the number anyway.** Even with an "understanding only" label, someone may use it to make a dosing decision. A visible disclaimer limits this, and the risk is contained because there is only one user and no distribution.
4. **Personal health data.** A dose history is sensitive. With one local user and no sharing the exposure is low; where the data is stored is a decision for design.

Reversibility: high. Single user, no external contracts, nothing distributed.

Critique: done inline, no independent critic. No public contract or data-sharing change, and the commitments are easy to reverse.

| Claim / question | Class | Source / origin | Finding / limit |
|---|---|---|---|
| Not knowing how much medicine is left is a real problem | owner-reported | interview answer, 2026-12-05 | Experienced by the owner only, not validated with other people |
| The number is for understanding only | owner decision | interview Q2 | Defines scope; not evidence of how users will behave |
| One user, many medicines, repeated doses | owner decision | interview Q3, follow-up | — |
| Half-life is entered by the user | owner decision | interview Q4 | — |
| A sum of half-life decays from each dose is a useful approximation | assumption | general pharmacokinetic simplification, no source inspected | Not checked against a primary source; acceptable for understanding-only use |

## 7. Recommendation

**Direction (owner-accepted parts):** a single-user tool. The user adds medicines, entering each one's half-life, and logs any number of doses of each. For any date they pick, the tool shows an estimate of how much of each medicine is still in the body, calculated from all earlier doses. The output is labelled as an approximation, not dosing advice.

**Intended result:** the user can see, for any chosen date, roughly how much of each medicine remains, with no uncertainty about how the number was calculated.

**Major tradeoff:** a user-entered half-life and a simple model keep the product small and the source of every number clear, at the cost of accuracy and convenience.

**Rejected alternatives:**
- Built-in drug database: needs data collection, checking and upkeep, and a wrong entry becomes the app's mistake.
- Supporting dosing decisions: a higher safety and regulatory bar than this idea needs.

**Proposals not yet confirmed by the owner:** a simple half-life decay model, a per-medicine curve or value as the output, and no reminders or doctor sharing. These are nonblocking: `specify` can confirm them in its first pass.

Outcome: ready-for-specify

Next action: `/sdd:specify medicine-level-tracker`

## 8. Open questions

| Unknown | Consequence | Blocking? | Verification action | Owner |
|---|---|---|---|---|
| Is a simple half-life decay model enough, or are absorption delay and dose form needed? | Changes how complex and accurate the estimate is | nonblocking | Confirm during specify | MykhailoYarushevskyi |
| Output format: a single value for the chosen date, or a curve over time? | Shapes the main screen | nonblocking | Confirm during specify | MykhailoYarushevskyi |
| Reminders and doctor sharing: excluded? | Changes scope | nonblocking | Confirm during specify | MykhailoYarushevskyi |
| Unit of "how much": mg remaining, or percent of a dose? | Affects what is entered and shown | nonblocking | Confirm during specify | MykhailoYarushevskyi |
| Platform (mobile, web, desktop) | Constrains design | nonblocking | Decide at specify or design | MykhailoYarushevskyi |

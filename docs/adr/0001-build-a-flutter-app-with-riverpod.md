---
status: Accepted
owner: "MykhailoYarushevskyi"
reviewers: []
updated_at: "2026-12-05"
feature_size: "S"
ticket: "docs/idea-brief.md"
---

# 0001 — Build the app with Flutter for Android + iOS, with Riverpod for state

- **Status:** Accepted
- **Date:** 2026-12-05
- **Deciders:** MykhailoYarushevskyi (owner), with Claude in the `survey` foundation session

## Context

The repository is empty. The idea brief fixes the platform as a Flutter mobile app (brief §5, an owner-required constraint). The remaining choices were which mobile platforms to target and how to manage UI state, which every screen depends on.

## Decision drivers

- Owner-required platform: Flutter mobile (idea brief §5).
- Domain logic must be testable without a device (spec §6: accuracy is checked by an automated reference suite).
- One small app with a handful of screens (spec .size = S).

## Considered options

1. **Riverpod** — compile-safe providers, test overrides, no BuildContext dependency.
2. **Provider + ChangeNotifier** — the MVVM approach in the official Flutter architecture guide.
3. **Bloc / Cubit** — explicit events and states, more boilerplate.
4. **setState only** — no library.

Platforms considered: Android + iOS, Android only, iOS only.

## Decision outcome

**Chosen:** Flutter targeting **Android + iOS**, with **flutter_riverpod** for state and dependency injection. Riverpod lets tests replace repositories and the clock with provider overrides, which the accuracy suite needs, and it adds less ceremony than Bloc for an app of size S.

## Consequences

**Positive**
- One codebase builds both mobile platforms.
- Repositories and the clock can be swapped in tests without a device.

**Negative**
- iOS builds need Xcode and signing setup on the developer's Mac.
- Riverpod is a dependency every presentation file relies on, so replacing it later means touching every screen.

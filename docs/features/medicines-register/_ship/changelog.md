# Changelog — medicines-register

## medicines-register — register, list and correct your Medicines, kept only on your phone

**What:** The Medicine taker can now add each Medicine they take with its name and Half-life (a positive number of hours or days). They see all their Medicines in one list sorted by name, and they can fix a typo in a Medicine's name or Half-life in place. The app refuses invalid values and duplicate names, whatever their letter case. Medicines survive closing the app, a force-quit and a phone restart. They never leave the phone: there is no account, no network permission and no OS backup of the data. This is roadmap step 2, and the Dose log (step 3) builds on it.

**Why:** Every estimate the app will make needs the Medicine taker's Medicines and their Half-lives first ([spec](../spec.md) §1, §2). The key decisions:
- [ADR-0001](../adr/0001-store-half-life-as-entered-amount-and-unit.md): the Half-life is stored as the amount and unit that were entered, so "58 days" displays as "58 days".
- [ADR-0002](../adr/0002-enforce-unique-names-with-a-normalised-name-key.md): a normalised name key with a unique index keeps names unique regardless of letter case, and the database backs up the domain check.
- [ADR-0003](../adr/0003-keep-medicine-data-in-the-os-sandbox-excluded-from-backups.md): the data stays in the OS sandbox and is excluded from Android and iOS backups. If iOS cannot exclude it, the list shows a warning for that launch.
- [ADR-0004](../adr/0004-route-screens-with-go-router.md): the screens are routed with `go_router`.

**How to use:** Open the app. An empty list offers **Add your first Medicine**. Otherwise tap **+**, type a name (for example "Ibuprofen") and a Half-life (for example "2", with **Hours** or **Days**), and tap **Save**. A "Medicine saved" message confirms it, and "Ibuprofen" appears in the list with "2 hours" under its name. To correct a Medicine, tap it in the list, change it and save. **Cancel** or back discards the change. The flows are in [ux-flows.md](../ux-flows.md).

**Operational notes:**
- Migration: the drift `schemaVersion` goes from 1 to 2. The `onUpgrade` step `from < 2` creates the `medicines` table and its unique name-key index ([data-model.md](../data-model.md), schema dump `drift_schemas/drift_schema_v2.json`). It runs on its own the first time the updated app opens an existing database. There is no server and nothing to deploy.
- Feature flag / config: none. Android: `allowBackup=false`, with backup and data-extraction rules that exclude every domain, and no `INTERNET` permission. iOS: the database directory is marked excluded from backup at launch.
- New dependencies: `go_router` 17.5.0 (pinned), `path_provider` ^2.1.6, `sqlite3` ^3.5.2 and `characters` ^1.4.1.
- Rollback: revert the merge and reinstall the previous build. drift has no down-migration, and this downgrade path has not been tested. To roll back safely, clear the app's data (or reinstall), and accept that the registered Medicines are lost.
- Before release, run the manual checks in [release-checks.md](../release-checks.md) (RC-1 to RC-8) on the reference phone. RC-6 (iOS backup exclusion) can only run on an iOS device.

**Acceptance criteria delivered:** AC-01 to AC-12, including AC-08b. Register a Medicine (AC-01). Invalid Half-life and name are rejected and the input is kept (AC-02, AC-03). Names are unique regardless of case, on add and on rename (AC-04, AC-08). The list is sorted by name, shows the unit as entered, and invites the first add when empty (AC-05, AC-06). An edit changes the same Medicine in place and invalid edits are refused (AC-07, AC-08b, AC-09). Leaving the form discards the draft (AC-10). Medicines survive a restart (AC-11). Nothing leaves the phone (AC-12).

**Known follow-up:** spec §8 Q-1. `HalfLife.elapsed` breaks down for extreme Half-lives (for example 1e10 days or more). It is unused in this step, and step 4 (Estimate view) has to decide how to handle it before it relies on `elapsed`.

# medicine_level_tracker

**English** · [Українська](README.uk.md)

Offline, single-user Flutter app that estimates how much of each medicine remains in the body at a chosen moment. The estimate is an approximation, not medical advice.

Foundation: [docs/architecture-map.md](docs/architecture-map.md) · plan: [docs/roadmap.md](docs/roadmap.md) · conventions and local checks: [CLAUDE.md](CLAUDE.md).

## How to use the app

> **Important:** the app shows *estimates* from a simple half-life model. They are not measured
> blood levels and not medical advice. Never change how you take a medicine because of them —
> ask your doctor or pharmacist.

Everything stays on your phone. There is no account, no sign-in and no internet connection needed.

The app is in English or Ukrainian, following your phone's language (any other language shows
English). The names below are the English ones.

### 1. Add your medicines

1. On the **Medicines** screen, tap the **+** button (or **Add your first Medicine** the first time).
2. Type the **Name** (up to 100 characters; every name must be different).
3. Type the **Half-life** and choose **Hours** or **Days**. You usually find the half-life in the
   medicine's leaflet. Decimals are fine — `1.5` and `1,5` both work.
4. Tap **Save**.

Your medicines appear in a list showing each name and half-life.

**To change a medicine**, tap it in the list, then tap the **pencil** icon at the top.

### 2. Log each dose you take

1. Tap the **pill** icon at the top of the **Medicines** screen (or the **+** button on a medicine's
   page).
2. Choose the **Medicine**.
3. Type the **Amount** in mg.
4. Check the **Date and time**. It starts at the current time; use the calendar and clock buttons if
   you took the dose earlier. A dose cannot be logged in the future.
5. Tap **Save**.

**To see all doses of a medicine**, tap the medicine in the list. Its doses are listed newest first.

**To fix a dose**, tap it in that list, change what is wrong and tap **Save**. To remove it, tap the
**bin** icon on the same screen.

**To delete a medicine**, open it and tap the **bin** icon at the top. The app tells you how many
doses will be deleted with it and asks you to confirm. This cannot be undone.

### 3. See how much is left

1. On the **Medicines** screen, tap the **hourglass** icon (**Remaining amounts**).
2. You see one line per medicine with the estimated amount still in your body **right now**, its
   half-life and how many doses were counted.
3. To check another moment, tap the date at the top, pick a date and then a time — in the past or
   in the future. Tap **Back to now** to return to the current moment.

Good to know:

- Only doses taken at or before the chosen moment are counted.
- For a future moment, the app does **not** assume you will take more doses — it counts only the
  doses you have already logged.
- Very small amounts show as **less than 0.01 mg**; a medicine with no doses yet shows **0 mg**.
- Tap a medicine on this screen to open its doses.

### How the estimate works

For every logged dose, the amount halves once per half-life that has passed since you took it. The
app adds up what is left of all doses. For example, 100 mg of a medicine with an 8-hour half-life
leaves about 50 mg after 8 hours and about 25 mg after 16 hours.

The real amount in your body also depends on things the app ignores — how the medicine is absorbed,
your metabolism, other medicines — so treat the number as a rough guide only.

### Your data

- Your medicines and doses are stored only on this phone and survive restarts.
- The app keeps its data out of phone backups (Android backup and iCloud). On iPhone, if that
  fails, a warning appears at the top of the **Medicines** screen.
- Deleting the app deletes all its data.

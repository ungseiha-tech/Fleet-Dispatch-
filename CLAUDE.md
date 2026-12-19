# Floor guide for AI assistants (read first)

HPM (Group HPM / One More Ltd) apps for managing staff in the field. The users are about 200 cleaners in Cambodia, most of whom **cannot read Khmer**, plus about 20 supervisors and team leaders.

## Where things are

| Path | What | Edit how |
|---|---|---|
| `cleanops/index.html` | CleanOps app: Control Room screens and the picture-only cleaner app. Demo data and simulation live here too. | Plain HTML, CSS and JS. No build step. |
| `cleanops/live.js` | Live mode, used only when `config.js` has keys: Supabase sync, offline outbox, phone activation, QR camera, supervisor login | Wraps functions from index.html (`scan`, `addPhoto`, `verify`…). If you rename one there, update it here. |
| `cleanops/config.js` | Supabase URL and anon key. Empty = demo. | Never put the `service_role` key anywhere. |
| `cleanops/sw.js` | Offline cache | Bump `V` when the files in the app shell change |
| `cleanops/qr-sheet.html` | Printable zone QR stickers | |
| `cleanops/vendor/` | Pinned third-party libraries (supabase-js 2.120.1, jsQR 1.4.0, qrcode-generator 2.0.4) | Don't edit. Replace the whole file to upgrade. |
| `supabase/schema.sql` | Tables, row-level security, cleaner functions (`activate_device`, `cleaner_pull`, `cleaner_push`), daily job generation | Must stay safe to run again: `create … if not exists` / `create or replace` |
| `supabase/seed.sql` | Demo sites, zones, job types and routine | |
| `docs/SETUP.md` | Go-live guide for HPM staff with no programming background | Keep it plain English, step by step |
| `docs/decisions.md` | Why things are the way they are | Add a line whenever a design decision is made |
| `hpmone/index.html` | HPM One demo: directory-driven app for all staff (My Day, tasks, requests, team, reports, directory, settings; level 0 gets the picture screen). Runs on `sample-directory.js` and localStorage only. | Its rules copy `supabase/hpmone.sql` (`one_*` functions). Change both together. |
| `supabase/hpmone.sql`, `hpmone-seed.sql` | HPM One database: directory with reporting-line paths, tasks and requests (`one_items`), routing by approval limits, escalation, CSV import. Run after `schema.sql`. | Safe to re-run. People only write through `one_*` functions. Sample people: regenerate the seed, `sample-directory.js` and `people-template.csv` together. |
| `fleet-dispatch-live.html` | Vehicle booking. A separate app, not yet joined to CleanOps. | |
| `hpm-workspace-kit/` | Template for HPM's whole work folder (floor guide, PLACEMENT.md, LOG.md, autosave hook) | `template/` is copied by the user; keep it generic |

## Rules that matter

- **Cleaner screens use pictures, colour and sound, never text that has to be read.** Text is only a small caption. Every new step needs an icon, a spoken line in `SAY` (Khmer + English) and a tone.
- Khmer strings in `T` and `SAY` need checking by a native speaker. Don't present them as final.
- Cleaners use **their own phones**. No GPS tracking, nothing in the background, and no access to their photos or contacts (see `docs/privacy-notice.md`).
- Cleaners (the anon role) never touch tables directly, only the token-checked `cleaner_*` functions.
- Everything a cleaner does must work offline. Queue it with `queue()` in `live.js`, with a client-made uuid so re-sending is harmless.
- The time zone is `Asia/Phnom_Penh` (`app_tz()`).
- Brand: navy `#1F3864`, gold `#C9A227`, cream `#F7F1E6`; Oswald + Source Sans 3; Kantumruy Pro for Khmer.

## Testing

- Demo: `cd cleanops && python3 -m http.server 8765`, then open `/` (Control Room) or `/#cleaner` (cleaner screen).
- Database: load `schema.sql` and `seed.sql` into a local PostgreSQL 16 with stand-ins for Supabase's `auth.uid()`, `storage` and `supabase_realtime`. Run both files twice to prove they can be re-run.
- Live app without Supabase: route `https://*.supabase.co/**` in Playwright to a handler that runs the same SQL against the local database.

## Where new files go

- Database changes → `supabase/` (a new numbered file such as `supabase/migrations/002_xxx.sql` once live; never edit tables by hand in production).
- Staff-facing documents → `docs/`.
- A new app → its own top-level folder, with a row added to the table above.
- Scratch, test and screenshot files never go in the repo.

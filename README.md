# HPM apps

| Folder / file | What it is |
|---|---|
| `cleanops/` | **HPM CleanOps**: cleaning works control for about 200 staff. A Control Room for supervisors (`#admin`) and a picture-only phone app for cleaners. With no settings it runs as a demo. |
| `supabase/` | Database for CleanOps: `schema.sql` (tables, security, cleaner functions), `seed.sql` (demo sites and zones), `schedule.sql` (daily jobs), `staff-template.csv` |
| `docs/SETUP.md` | Step-by-step guide to going live (Supabase + Netlify) |
| `docs/privacy-notice.md` | What the app does on staff phones (translate to Khmer) |
| `hpmone/` | **HPM One**: one app for every staff member; screens and rights come from the staff directory. Demo with 72 sample people (`hpmone/index.html`, "Viewing as" picker). Database: `supabase/hpmone.sql` + `hpmone-seed.sql`; directory template `supabase/people-template.csv`. Plan: `docs/hpm-one/`. |
| `fleet-dispatch-live.html` | Vehicle booking (separate) |
| `hpm-workspace-kit/` | Folder design for all HPM work: floor guide, placement rules, handover log, Git autosave. See its README. |

Try the demo locally: `cd cleanops && python3 -m http.server`, then open http://localhost:8000. Add `#cleaner` for the cleaner-only screen.

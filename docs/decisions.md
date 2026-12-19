# Decisions log

Newest at the bottom. One line each: what was decided, and why.

- **2026-12-18** One central system for all roles, not separate apps. It gives one source of truth, one install and one staff list.
- **2026-12-18** The cleaner app uses pictures, colour and sound only. Most cleaners can't read Khmer.
- **2026-12-18** Cleaners use their own phones. The app is a web app added to the home screen (no app store). Phones are activated by a QR code from a supervisor, with no passwords.
- **2026-12-18** Supabase is the database (free to start, HPM owns the data, photo storage and live updates built in). Netlify is the website host.
- **2026-12-18** No GPS. Location is proven by scanning a zone QR sticker. If the camera fails, a manual zone pick is allowed but flagged to supervisors.
- **2026-12-18** Offline first. Phone actions go to an outbox and sync later with the real times. Re-sending is harmless because each action has an id made on the phone.
- **2026-12-19** (proposed, awaiting HPM sign-off) Build **HPM One**, one central app for all staff instead of separate apps. Screens and rights come from the staff directory (position level L0–L5 plus "reports to"); you see your own work and everyone below you. Every activity is a task with the same 6 steps (create, assign, do, prove, verify, report). CleanOps and Fleet become modules. Plan: `docs/hpm-one/plan-a3.html` (PDF next to it); demo: `docs/hpm-one/demo-animation.html`.
- **2026-12-19** HPM One first build (directory, tasks, requests, escalation) uses 72 **made-up** sample people until HPM sends the real directory, position levels and approval limits. Requests go to the nearest boss whose limit covers the amount; vehicle requests go to whoever has the `dispatcher` role. Late tasks go up one level at 0, 15 and 45 minutes late, never above managers (L4). A directory import is all-or-nothing: one bad row or a reporting loop and nothing is saved. Directory admins are the Director (L5) and anyone with the `hr` role, and they can change anyone's position, so give `hr` only to trusted HR staff.

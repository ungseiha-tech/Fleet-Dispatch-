# Decisions log

Newest at the bottom. One line each: what was decided, and why.

- **2026-12-18** One central system for all roles, not separate apps. It gives one source of truth, one install and one staff list.
- **2026-12-18** The cleaner app uses pictures, colour and sound only. Most cleaners can't read Khmer.
- **2026-12-18** Cleaners use their own phones. The app is a web app added to the home screen (no app store). Phones are activated by a QR code from a supervisor, with no passwords.
- **2026-12-18** Supabase is the database (free to start, HPM owns the data, photo storage and live updates built in). Netlify is the website host.
- **2026-12-18** No GPS. Location is proven by scanning a zone QR sticker. If the camera fails, a manual zone pick is allowed but flagged to supervisors.
- **2026-12-18** Offline first. Phone actions go to an outbox and sync later with the real times. Re-sending is harmless because each action has an id made on the phone.

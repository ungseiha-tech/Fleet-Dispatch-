# HPM CleanOps: going live

This guide takes the demo to a real system that HPM owns. One person with basic computer skills can do it in about 2 hours. You need no programming.

**What you will have at the end**

- **One web address**, for example `https://hpm-cleanops.netlify.app`.
  - Cleaners open it on their own phone and add it to the home screen. It works like an app and keeps working with no signal.
  - Supervisors open the same address ending in **`#admin`** on a laptop or phone. That is the Control Room.
- **One database (Supabase)** that holds all jobs, photos, staff and reports. HPM owns it.

**What it costs**

- **Netlify** (the website): free.
- **Supabase** (the database): the free plan is fine for a pilot.
  - Photos are the main cost. Each photo is about 20–30 KB. With 200 cleaners doing about 6 jobs a day at 2 photos each, that is roughly 60 MB a day.
  - The free plan's photo storage (about 1 GB at the time of writing) fills in about 2–3 weeks.
  - For all 200 staff, either move to the **Pro plan (about US$25/month)** or delete photos older than 2 weeks.
  - Check current prices at supabase.com/pricing.

---

## Step 1: Create the database (Supabase), about 20 minutes

1. Go to **supabase.com** and sign up with an HPM email address. Don't use a personal one: the account belongs to the company.
2. Click **New project**.
   - Name: `hpm-cleanops`.
   - Choose a strong database password and keep it safe.
   - Region: **Southeast Asia (Singapore)**.
   - Wait about 2 minutes while it is created.
3. Open **SQL Editor → New query**. Open the file `supabase/schema.sql` from this project, copy everything, paste it and click **Run**. It should say "Success".
4. Make another **New query**. Paste everything from `supabase/seed.sql` and click **Run**. This adds demo sites, zones, job types and a daily schedule. You will replace them with HPM's real ones in Step 4.
5. **Daily jobs:**
   - Go to **Database → Extensions**, search for `pg_cron` and switch it on.
   - Then in the SQL Editor, run `supabase/schedule.sql`.
   - New jobs will now appear every morning at 05:01 Cambodia time.
6. Go to **Project Settings → API**. Copy two values:
   - **Project URL**
   - **anon public** key

   ⚠️ Never copy or share the **service_role** key. It can bypass all protection.

## Step 2: Put the two values in the app, 2 minutes

Open `cleanops/config.js` and paste them in:

```js
window.CLEANOPS_CONFIG = {
  SUPABASE_URL: 'https://xxxxxxxx.supabase.co',
  SUPABASE_ANON_KEY: 'eyJhbGciOi...',
};
```

The anon key is safe to publish. Cleaners can only use the app's own functions, which check their activated phone, and supervisors must log in.

## Step 3: Publish the website (Netlify), about 10 minutes

**Option A, easiest:**

1. Go to **app.netlify.com/drop**.
2. Drag the whole **`cleanops`** folder onto the page.
3. You get a web address. In **Site settings → Change site name**, rename it to something like `hpm-cleanops`.

To update the app later, drag the folder again.

**Option B, automatic updates:**

1. In Netlify choose **Add new site → Import from GitHub** and pick this repository.
2. The included `netlify.toml` already says to publish the `cleanops` folder.

Every change pushed to GitHub then goes live by itself.

## Step 4: Put in HPM's real data, about 1 hour

All of this is in Supabase's **Table Editor**. It works like a spreadsheet.

| Table | What to enter | Notes |
|---|---|---|
| `sites` | Each building or place: short code (`HQ`), name, an emoji icon | |
| `zones` | Every place that gets a QR sticker: code (`HQ-01`), site, name | The code is what the sticker contains. Keep it short. |
| `teams` | Team code, name, site | |
| `staff` | Everyone, using the template `supabase/staff-template.csv` | Table Editor → staff → **Insert → Import data from CSV**. `role` must be exactly `Cleaner`, `Team Leader`, `Supervisor` or `Manager`. |
| `routines` | The daily plan: which zone, which job type, what time, which days | One row per job time. Leave `assignee` empty to let the system share work fairly among cleaners at that site. |
| `task_types` | Job types and their checklists | The demo ones are a good start. |

When you are done, delete the demo rows you don't need. Then run `select generate_daily_tasks(app_today());` in the SQL Editor to make today's jobs.

## Step 5: Give supervisors a login, 5 minutes each

1. In Supabase go to **Authentication → Users → Add user → Create new user**. Enter their email and a password, and tick "Auto confirm".
2. Copy the new user's **UID**.
3. In the SQL Editor, link it to their staff number:

   ```sql
   update staff set auth_user = 'PASTE-UID-HERE' where id = 'HPM001';
   ```

4. They open `https://YOUR-SITE.netlify.app/#admin`, sign in, and bookmark it.

Team leaders can have logins too. They get the same Control Room.

## Step 6: Print the zone QR stickers

1. Sign in to the Control Room.
2. Click **Print zone QR stickers** at the bottom of the menu.
3. Choose a site and click **Print**.
4. Use sticker paper, or plain paper and laminate it.
5. Stick each one at the entrance of its zone, at eye height, out of rain and direct sun.

## Step 7: Set up each cleaner's phone, about 3 minutes per person

Do this together with the team leader, for example at the start of a shift.

1. In the Control Room open **Staff**. Find the person and click **📱 Activate**. A big QR code appears.
2. The cleaner points their **normal phone camera** at it and taps the link that pops up. The app opens already linked to them, with no password.
3. **Add to home screen:**
   - **Android:** tap the yellow ⬇️ button in the app.
   - **iPhone:** tap Share → **Add to Home Screen**. Then open the app from the home screen and **scan the same code once more** inside the app. iPhones keep the home-screen app separate from the browser.
4. Show them the day: ▶ start, 📷 scan the sticker, 📸 photo, tap the pictures, 📸 photo, 🎉. And the red 🆘 button.

The code works for 48 hours. If a phone is lost or someone leaves, click **📵** next to their name. That phone stops working at once.

---

## How it works offline

- Everything a cleaner does is saved on the phone first, then sent when there is signal.
- The cloud at the top of the cleaner's screen shows this:
  - ☁️✅ everything has been sent.
  - ☁️⏳3 or 📵3: 3 actions are waiting to send. Nothing is lost.
- Times are the real times on the phone, even if they arrive hours later.

## If the camera can't scan

If a phone's camera can't scan, the cleaner taps ✋ and picks the zone from pictures. The job is then marked **"started without QR"** in the Control Room, so supervisors can follow up. Usually the camera permission was denied: phone **Settings → Apps → Chrome → Permissions → Camera → Allow**.

## Privacy

Staff use their own phones, so tell them clearly what the app does and doesn't do. Use the notice in `docs/privacy-notice.md`, translated to Khmer and read aloud.

## Safety checklist

- [ ] Only the **anon** key is in `config.js`, never `service_role`.
- [ ] The Supabase account uses an HPM email, and at least 2 managers know how to log in.
- [ ] Turn on 2-step login for the Supabase and Netlify accounts.
- [ ] Remove demo staff such as "Example Supervisor" before going live.
- [ ] A native Khmer speaker has checked the Khmer words and spoken sentences (in `cleanops/index.html`, look for `const T=` and `const SAY=`).

## Changing the time zone

The system uses Cambodia time (`Asia/Phnom_Penh`). To change it, edit the `app_tz()` line near the top of `supabase/schema.sql` and run that line again in the SQL Editor.

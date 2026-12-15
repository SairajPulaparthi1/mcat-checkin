# Daily Check-in

- `index.html`: the link you send. It has two forms: a morning check-in (wake-up, routine, study spot, objectives, photo) and a night reflection (objectives done, dinner, activities, show). `?form=morning` or `?form=night` opens one directly; otherwise it goes by the time of day.
- `history.html`: your private page. It shows a calendar, the streak, the share of objectives done, and each day's morning and night answers.
- Every submit is saved in Supabase and emailed to you right away.

## Setup (about 15 minutes)

### 1. Supabase database
1. Open `supabase/setup.sql`. Replace `YOUR_EMAIL@gmail.com` (it appears 2 times) with your email.
2. In Supabase, go to **SQL Editor**, paste the whole file and click **Run**.

### 2. Email notifications (Resend, free)
1. Sign up at resend.com with the **same email** you used above, then create an API key.
2. In the Supabase SQL Editor, run this one line with your key:
   ```sql
   select vault.create_secret('re_YOUR_KEY_HERE', 'resend_api_key');
   ```
   The key stays encrypted in Supabase and never goes in your website files.

### 3. Connect the pages
1. In Supabase, go to **Project Settings → API** and copy the **Project URL** and the **anon public** key.
2. Paste them into `config.js`. The anon key is safe to publish, because the database rules only let visitors add check-ins, never read them.
3. In Supabase, go to **Authentication → URL Configuration** and add your GitHub Pages address, such as
   `https://YOUR-USERNAME.github.io/daily-checkin/history.html`, under **Redirect URLs**.
   This lets the sign-in link on the history page work.

### 4. Publish on GitHub Pages
1. Create a new GitHub repo, such as `daily-checkin`, and upload everything in this folder.
2. In the repo, go to **Settings → Pages**, set Source to the `main` branch and the `/ (root)` folder, then save.
3. After about a minute your links are ready:
   - Send this one to the person: `https://YOUR-USERNAME.github.io/daily-checkin/`
   - Keep this one for yourself: `https://YOUR-USERNAME.github.io/daily-checkin/history.html`

## Checking it works
You're the only one who sets anything up. The person only gets the link.

**Before Supabase is connected,** both pages run in preview mode on their own: the person's view is fully clickable, and your view shows sample data.

**Once it's live:**
1. Open the person's link yourself, on your phone if you can, and submit a test check-in. This is exactly what they'll do.
2. You should get the email within a few seconds.
3. Open `history.html`, sign in, and today should be lit up.
4. To delete the test entry, go to Supabase **Table Editor → checkins** and delete the row.

You can add `?demo` to either link (`.../daily-checkin/?demo` or `.../history.html?demo`) to see preview mode again. Nothing is saved in preview mode.

## Daily photo
- The person must take a photo with their laptop webcam before they can submit the morning check-in. The night reflection has no photo. It works in Chrome on Windows.
- The first time, Chrome asks to use the camera, and they click **Allow**. If they click Block by mistake, they can click the camera icon at the right end of the address bar, choose Allow, and reload the page.
- Photos are saved in a private Supabase Storage bucket called `checkin-photos`. Only you can view them, by signing in to `history.html`.
- In your Mission Log, a teal dot marks each day with a photo you haven't reviewed. Open the day and click **Accept photo**.
- `setup.sql` sets all of this up. If you already ran an older copy, run the new one again. It's safe to re-run.

## Objectives
The morning objectives are saved in Supabase and also remembered by the browser they were typed in, so the night form can ask about each one. On a different browser or computer, the night form asks the person to type them again. They are not looked up online, because the site is public and has no sign-in for the person.

A night reflection sent before noon counts for the day before, so one finished after midnight lands on the right day.

## Reminder emails
`reminder/reminder.gs` sends both links every day, at about 8:30 AM and 10:00 PM. Setup steps are at the top of the file.

## More admins
Each admin sees the whole Mission Log, photos included, and can accept photos.
1. In the Supabase SQL Editor, run `insert into public.admins values (lower('their@email.com'));`
2. In Supabase, go to **Authentication -> Users -> Add user -> Create new user**. Enter their email and a starter password, and tick **Auto Confirm User**. They can change it at the bottom of the Mission Log. (The emailed sign-in link only works for members of the Supabase project team.)
3. For notifications, add their email to `OTHER_ADMINS` in the Apps Script and run `setup` again.

## Changing the questions
Edit the `FORMS` list in `config.js`. The pages, the emails and the Mission Log all follow it.

## Troubleshooting
- **No email arrives:** in Supabase, open **Table Editor → net._http_response** to see Resend's reply.
- **History page is empty:** make sure the email you signed in with is in the `admins` table.

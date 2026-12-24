# Wood Chipper Machine Tracker

Daily machine log and dashboard for the Sampoorna Savayava Krushi Sangha, Malavalli.

## 1. Publish on GitHub Pages
1. On github.com create a repository, e.g. `rotary-woodchipper-project-tracker`. On a free plan it must be **Public** for Pages. This is safe: the code holds no farmer records.
2. **Add file > Upload files**: upload `index.html`, `config.js`, `setup.sql`, `README.md`, `banner.jpg`, `villages.js`. Commit.
3. **Settings > Pages > Deploy from a branch > main > / (root) > Save**.
4. In a few minutes the site is at `https://YOUR_USERNAME.github.io/rotary-woodchipper-project-tracker/`.

It starts in **demo mode**. Use made-up names to try it.

## 2. Connect the shared database and SMS sign-in (before real data)
1. Create a project at supabase.com (choose an India region).
2. **SQL Editor**: paste `setup.sql` and Run.
3. **SQL Editor**: add each person, country code first:
   `insert into public.members values ('919800000000','editor'), ('919800000001','viewer');`
4. **Authentication > Hooks > Before User Created**: choose `allow_listed_phone`.
5. **Authentication > Sign In / Providers**: enable **Phone** and connect an SMS provider. SMS is paid, and India requires TRAI DLT registration (check what your provider needs). Turn Email sign-up off.
6. **Project Settings > API**: copy the Project URL and the anon/publishable key into `config.js`.

The Dashboard is public and shows totals only. Farmer records need SMS sign-in. `editor` can add, edit and delete; `viewer` can only see records.

### Email sign-in (pilot)
`config.js` has `LOGIN: "email"`. Add each person under **Authentication > Users > Add user**, add their email to `members`, and turn off **Allow new users to sign up**. Change to `"phone"` once SMS is set up.

## Rules
- Record only the **last 4 digits** of Aadhaar. Never put the full number in any field.
- Tell farmers what is recorded and why, and get their consent.
- Never upload farmer data (CSV exports) to GitHub.
- Back up: download the CSV every month and keep it privately.
- Demo entries are not moved to the database.

## Not included yet
Expenses and maintenance, pending payments, waste/mulch weight, photos, offline entry, editing history.

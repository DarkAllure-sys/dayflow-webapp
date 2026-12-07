# DayFlow + Supabase setup

## 1. Create Supabase project

Create a project at https://supabase.com and copy:

- Project URL
- Publishable key

## 2. Create database tables

Open Supabase **SQL Editor**, create a new query, paste `supabase/schema.sql`, and run it.

## 3. Configure authentication

In Supabase:

1. Open **Authentication → Providers → Email**.
2. Enable Email.
3. For production, enable email confirmation if required.
4. Open **Authentication → URL Configuration**.
5. Set **Site URL** to your Netlify URL.
6. Add `https://YOUR-SITE.netlify.app/**` to Redirect URLs.

## 4. Add browser configuration

Edit `js/supabase-config.js` and replace:

- `YOUR_SUPABASE_PROJECT_URL`
- `YOUR_SUPABASE_PUBLISHABLE_KEY`

These are browser publishable values. They are not secret API keys. Database access is protected by Row Level Security from `supabase/schema.sql`.

## 5. Deploy

Commit and push the project to GitHub, then import it into Netlify. The publish directory is the repository root (`.`).

Existing `localStorage` data remains available as an offline fallback, but new sign-in and registration actions use Supabase.

# DayFlow Deployment Guide

This guide publishes the existing DayFlow static web app through GitHub and Netlify, and optionally connects it to Supabase.

No application source files need to be changed for basic GitHub + Netlify hosting.

## Prerequisites

Create accounts for:

- GitHub: https://github.com
- Netlify: https://www.netlify.com
- Supabase: https://supabase.com

Install Git on your computer and open Terminal.

---

## 1. Prepare the Project

Open Terminal and change to the project directory:

```bash
cd "/Users/johnricksimac/Downloads/dayflow-WEBAPP 2"
```

Confirm that the project contains:

```text
index.html
manifest.json
sw.js
css/
js/
icons/
```

No build system is required. Netlify will publish the files directly.

---

## 2. Create a GitHub Repository

### Option A: Create it on GitHub

1. Visit https://github.com/new.
2. Enter a repository name, for example `dayflow-webapp`.
3. Choose **Public** or **Private**.
4. Do not select **Add README**, `.gitignore`, or a license because the project already exists locally.
5. Click **Create repository**.

Copy the repository URL shown by GitHub. It will resemble:

```text
https://github.com/YOUR_USERNAME/dayflow-webapp.git
```

### Initialize Git locally

Run:

```bash
git init
git add .
git commit -m "Initial DayFlow deployment"
git branch -M main
git remote add origin https://github.com/YOUR_USERNAME/dayflow-webapp.git
git push -u origin main
```

Replace `YOUR_USERNAME` and `dayflow-webapp` with the GitHub username and repository name you selected.

### Option B: Create and push with GitHub CLI

If GitHub CLI is installed:

```bash
gh auth login
gh repo create dayflow-webapp --public --source=. --push
```

Use `--private` instead of `--public` if the repository should be private.

---

## 3. Deploy the Repository to Netlify

1. Sign in to Netlify.
2. Select **Add new project**.
3. Select **Import an existing project**.
4. Choose **GitHub**.
5. Authorize Netlify if prompted.
6. Select the DayFlow repository.
7. Configure the deployment:

```text
Branch to deploy: main
Build command: Leave empty
Publish directory: .
```

8. Click **Deploy**.

Netlify provides a live HTTPS URL such as:

```text
https://your-site-name.netlify.app
```

The HTTPS URL is required for PWA installation and browser notifications.

---

## 4. Configure a Custom Netlify Domain

1. Open the deployed Netlify site.
2. Select **Domain management**.
3. Select **Add a domain** or **Add a custom domain**.
4. Enter your domain.
5. Follow Netlify's DNS instructions.
6. Wait for DNS verification and the Netlify certificate to become active.

---

## 5. Create a Supabase Project

1. Visit https://supabase.com/dashboard.
2. Click **New project**.
3. Choose an organization or create one.
4. Enter a project name.
5. Generate and securely save a database password.
6. Select a nearby region.
7. Click **Create new project**.

Do not share the database password or Supabase service-role key.

---

## 6. Create the DayFlow Database Schema in Supabase

1. Open the Supabase project.
2. Select **SQL Editor**.
3. Select **New query**.
4. Copy and run the following SQL.

```sql
-- ==========================================================
-- DayFlow database schema
-- ==========================================================

create table if not exists public.dayflow_app_data (
  user_id uuid primary key references auth.users(id) on delete cascade,
  data jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

alter table public.dayflow_app_data enable row level security;

drop policy if exists "Users can read their own data" on public.dayflow_app_data;
create policy "Users can read their own data"
  on public.dayflow_app_data
  for select
  using (auth.uid() = user_id);

drop policy if exists "Users can insert their own data" on public.dayflow_app_data;
create policy "Users can insert their own data"
  on public.dayflow_app_data
  for insert
  with check (auth.uid() = user_id);

drop policy if exists "Users can update their own data" on public.dayflow_app_data;
create policy "Users can update their own data"
  on public.dayflow_app_data
  for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Users can delete their own data" on public.dayflow_app_data;
create policy "Users can delete their own data"
  on public.dayflow_app_data
  for delete
  using (auth.uid() = user_id);

create or replace function public.dayflow_set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists dayflow_app_data_set_updated_at on public.dayflow_app_data;
create trigger dayflow_app_data_set_updated_at
before update on public.dayflow_app_data
for each row
execute function public.dayflow_set_updated_at();
```

The SQL should finish successfully and create:

```text
public.dayflow_app_data
```

Open **Table Editor** and confirm that `dayflow_app_data` exists.

---

## 7. Enable Supabase Email Authentication

1. Open **Authentication** in Supabase.
2. Select **Providers**.
3. Open **Email**.
4. Enable Email/Password authentication.
5. Open **URL Configuration**.
6. Add the Netlify URL under **Site URL**, for example:

```text
https://your-site-name.netlify.app
```

7. Add the Netlify URL and custom domain, if used, under **Redirect URLs**:

```text
https://your-site-name.netlify.app/**
https://your-custom-domain.com/**
```

If email confirmation is enabled, users must confirm their email before signing in.

For testing, you may temporarily disable confirmation under:

```text
Authentication → Providers → Email → Confirm email
```

Re-enable email confirmation for production when ready.

---

## 8. Get the Supabase Browser Credentials

1. Open **Project settings**.
2. Select **API** or **Data API**.
3. Copy:

```text
Project URL
Publishable key
```

In projects that still show it, the browser key may be labeled **anon public** instead of publishable.

Do not copy or publish the **service_role** key. It has administrator privileges and must never appear in frontend JavaScript.

---

## 9. Add Supabase to the Existing Frontend

This step requires a code change and is separate from basic static Netlify deployment.

### Add the Supabase JavaScript library

Add this before `js/app.js` is loaded in `index.html`:

```html
<script src="https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2"></script>
```

### Create the browser client

Add the following before application initialization code in `js/app.js`:

```javascript
const supabaseClient = window.supabase.createClient(
  'https://YOUR_PROJECT.supabase.co',
  'YOUR_SUPABASE_PUBLISHABLE_KEY'
);
```

Replace both placeholders with the credentials from Supabase.

The publishable/anon key is safe to use in browser code because Row Level Security protects the database table.

---

## 10. Connect Supabase Authentication

Replace the existing local registration and login logic with Supabase Auth.

### Registration

```javascript
async function registerWithSupabase(name, email, password, role) {
  const { data, error } = await supabaseClient.auth.signUp({
    email,
    password,
    options: {
      data: { name, role }
    }
  });

  if (error) throw error;
  return data.user;
}
```

### Login

```javascript
async function loginWithSupabase(email, password) {
  const { data, error } = await supabaseClient.auth.signInWithPassword({
    email,
    password
  });

  if (error) throw error;
  return data.user;
}
```

### Logout

```javascript
async function logoutFromSupabase() {
  const { error } = await supabaseClient.auth.signOut();
  if (error) throw error;
}
```

After sign-in, use the Supabase user ID for all database operations.

---

## 11. Load and Save DayFlow Data

### Load data

```javascript
async function loadSupabaseUserData() {
  const { data: authData, error: authError } =
    await supabaseClient.auth.getUser();

  if (authError) throw authError;
  if (!authData.user) return;

  const { data, error } = await supabaseClient
    .from('dayflow_app_data')
    .select('data')
    .eq('user_id', authData.user.id)
    .maybeSingle();

  if (error) throw error;

  appData = data?.data || getDefaultData();
}
```

### Save data

```javascript
async function saveSupabaseUserData() {
  const { data: authData, error: authError } =
    await supabaseClient.auth.getUser();

  if (authError) throw authError;
  if (!authData.user) return;

  const { error } = await supabaseClient
    .from('dayflow_app_data')
    .upsert({
      user_id: authData.user.id,
      data: appData
    }, {
      onConflict: 'user_id'
    });

  if (error) throw error;
}
```

Replace calls to `saveUserData()` with `saveSupabaseUserData()` once Supabase authentication is active.

For a one-time migration, existing data can be copied from browser `localStorage` into Supabase after a user signs in. Do not automatically expose or publish existing passwords; register new Supabase accounts first.

---

## 12. Update and Redeploy

Commit and push changes to GitHub:

```bash
git add .
git commit -m "Configure Supabase"
git push origin main
```

Netlify will automatically rebuild and deploy the latest commit.

To view deployment progress:

1. Open the Netlify site.
2. Select **Deploys**.
3. Open the latest deployment.

If a deployment fails, confirm:

```text
Publish directory: .
Build command: empty
```

---

## 13. Update the PWA Cache Version

Whenever deployed frontend files change, update the cache name in `sw.js`.

For example, change:

```javascript
const CACHE_NAME = 'dayflow-pwa-cache-v1';
```

To:

```javascript
const CACHE_NAME = 'dayflow-pwa-cache-v2';
```

Increase the version for every future frontend release. This forces browsers to download the updated application files.

---

## 14. Protect the Gemini API Key

The existing app may allow a Gemini API key to be entered in the browser. Do not include a real Gemini API key directly in `js/app.js`, HTML, GitHub, or Netlify public files.

For production Gemini requests:

1. Create a Netlify serverless function under `netlify/functions/gemini.js`.
2. Store `GEMINI_API_KEY` in Netlify:

```text
Site configuration → Environment variables
```

3. Call the serverless function from the frontend.
4. Keep Gemini credentials only on the server.

The local Smart AI fallback can continue to work without an API key.

---

## 15. Verify the Deployment

Open the Netlify HTTPS URL and verify:

1. The landing page loads.
2. Registration works.
3. Login and logout work.
4. Tasks and habits save.
5. Notes and preferences save.
6. Data is isolated between Supabase users.
7. Data disappears from the old browser if it is not migrated.
8. The PWA install option appears after the Service Worker registers.
9. Notification permission can be requested securely.
10. The app works after refreshing while online.

To test private access, sign in from a second browser or private window and confirm that no first-user data appears.

---

## 16. Security Checklist

- Never commit Supabase service-role credentials.
- Never commit database passwords.
- Never commit Gemini API keys.
- Keep Row Level Security enabled.
- Use Supabase Auth instead of storing plaintext passwords in `localStorage`.
- Require HTTPS through Netlify or a custom HTTPS domain.
- Re-enable email confirmation before public production use.
- Keep Supabase publishable/anon keys limited to browser use.

## Summary

```text
Local files
  → GitHub repository
  → Netlify HTTPS deployment
  → Supabase Authentication
  → Supabase dayflow_app_data table
  → Row Level Security per authenticated user
```

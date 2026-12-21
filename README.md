# Secret Santa Employee Portal

Single-page HTML/CSS/JavaScript website hosted on GitHub Pages, with Supabase PostgreSQL as shared persistent storage.

## What is included
- `index.html` — employee portal + admin panel
- `supabase/schema.sql` — database tables, access controls and SQL functions
- `README.md` — setup and deployment instructions

## 1. Create Supabase project
1. Go to https://supabase.com/ and create a free project.
2. Open **Project Settings -> API**.
3. Copy the **Project URL** and **anon/public key**. Never use or publish the `service_role` key.

## 2. Create database tables and functions
1. In Supabase, open **SQL Editor -> New query**.
2. Open `supabase/schema.sql` from this project.
3. Paste the full SQL into the editor and click **Run**.

The SQL creates employee, admin and assignment tables. Direct browser table access is revoked; the app uses restricted database functions (RPC).

## 3. Create the admin account
1. In Supabase, open **Authentication -> Users -> Add user**.
2. Create an organiser account using an email address you control.
3. Set the password you want to use for the admin login.
4. Copy the user's UUID from the Users list.
5. In SQL Editor, run this command after replacing the UUID:

```sql
insert into public.secret_santa_admins(user_id)
values ('PASTE-ORGANISER-USER-UUID-HERE');
```

The website's admin username is `fwilson`. The password is checked by Supabase Auth; it is not hardcoded in the website source.

## 4. Configure index.html
Open `index.html` in an editor and replace these three placeholders:

```javascript
const SUPABASE_URL = "YOUR_SUPABASE_PROJECT_URL";
const SUPABASE_ANON_KEY = "YOUR_SUPABASE_ANON_KEY";
const ADMIN_LOGIN_EMAIL = "YOUR_ADMIN_EMAIL";
```

- `SUPABASE_URL`: Supabase Project URL
- `SUPABASE_ANON_KEY`: Supabase anon/public key
- `ADMIN_LOGIN_EMAIL`: same email used to create the organiser account in Supabase Authentication

Do not put a Supabase `service_role` key in `index.html` or GitHub.

## 5. Upload to GitHub and enable GitHub Pages
1. Create a new GitHub repository, for example `secret-santa`.
2. Upload `index.html`, `README.md`, and the `supabase` folder.
3. Open repository **Settings -> Pages**.
4. Under **Build and deployment**, choose **Deploy from a branch**.
5. Select branch `main` and folder `/ (root)`, then save.
6. Wait for GitHub Pages to publish. Share the resulting HTTPS website URL with employees.

The SQL file is for Supabase SQL Editor; GitHub Pages does not execute SQL.

## 6. Run the draw
1. Open the published website.
2. Select **Admin** and sign in with username `fwilson` and the password set for the organiser account.
3. Add all employee names one by one.
4. After each employee is added, copy the one-time displayed access code and send it privately to that employee.
5. Once all employees are added, click **Generate Secret Santa draw**.
6. Employees open the same website URL on their own phones, enter their own codes, and reveal their assigned partner.

## Important behaviour and limitations
- At least two employees are required.
- Every employee gives to exactly one different employee; every employee receives exactly once.
- Nobody is assigned to themselves.
- The draw is saved in Supabase and stays available across devices and browser sessions.
- Generating another draw replaces the old assignments. Do not click it again after distributing results unless you intend to replace the draw.
- The database stores SHA-256 hashes of codes, not the original codes. Each code is shown only once when the admin adds the employee. Save/share it securely.
- This starter does not yet include employee deletion, code reset, rate limiting, audit logs, or an admin export. Add these before treating it as a high-security production application.
- Anyone who obtains an employee's secret code can reveal that employee's assigned partner. Share codes privately.
- The anon/public key is intended for browser use; database permissions and restricted SQL functions provide access control. Never publish the service-role key.

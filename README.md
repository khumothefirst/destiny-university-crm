# Destiny University CRM

## Android Studio app

This repository is also an Android Studio project. Open the project root in Android Studio, allow Gradle sync to finish, then run the `app` configuration on an emulator or Android phone.

The app loads the existing `index.html` CRM interface from Android assets. No additional Node or PowerShell server is required on Android. Internet access is required for Supabase authentication and data synchronization.

## Connect Supabase

The CRM uses Supabase Auth and Postgres for sign-in and records. The project URL and publishable key are configured in `index.html`; the publishable key is intended for browser use. The app does not use or require a service-role key.

1. In the Supabase Dashboard for this project, open **SQL Editor** and run [`supabase-schema.sql`](./supabase-schema.sql). This creates the tables, role-based access policies, server-side RPC functions, and the Realtime publication used for student-registration alerts.
2. In **Authentication → Users**, create an administrator account using an email address and password.
3. In **SQL Editor**, give that Auth user the administrator profile. Replace the sample email if needed:

   ```sql
   insert into public.profiles (id, role, name, title)
   select id, 'admin', 'CRM Administrator', 'Registrar - Administrator'
   from auth.users
   where lower(email) = lower('admin@destinyuniversity.com')
   on conflict (id) do update
   set role = excluded.role, name = excluded.name, title = excluded.title;
   ```

4. Enable email confirmation under **Authentication → Providers → Email**. Sign in as the administrator, add programs and student records, then create facilitator accounts in **Authentication → Users** and add their matching `public.profiles` rows. Students can submit a registration request from the Student sign-in option. Their request appears as an in-app notification for administrators, who can approve or reject it from **Student registrations**. Approval requires verifying the requested ID against an existing student record.
5. In **Authentication → URL Configuration**, allow `http://127.0.0.1:8766` and `destinyuniversity://auth/callback` as redirect URLs. The Android app uses the deep link to receive email-confirmation and password-recovery callbacks; local web use returns to its current origin.

Use `@destinyuniversity.com` addresses for Supabase Auth accounts (for example, `admin@destinyuniversity.com`); student accounts can use the student's ID as the email local-part, such as `DU-001@destinyuniversity.com`. Student sign-in uses the email address on the Supabase Auth account. The selected role must match the role assigned to that user's `public.profiles` row. Student registration requests do not create an app profile until approved, and approval requires a matching existing student record. Users can request a password-recovery email from the sign-in screen and choose a new password through its secure link.

The existing `destiny-data.json` is not uploaded or used by the connected app. Its local password hashes do not create Supabase Auth accounts; create/reset Auth users in the dashboard. Do not store account passwords in this repository. Review and transfer any records only through your approved data-handling process.

## Start the app

Run from this folder in Windows PowerShell 5.1:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
.\server.ps1
```

Open <http://127.0.0.1:8766/>. Keep the PowerShell window open while using the CRM; press `Ctrl+C` there to stop the local file server.

## Data access

Row Level Security restricts access by role: administrators can manage all records, facilitators can view active/on-leave students and append check-in notes, and students can view only their own record without staff notes. This prototype is not a production student-information system; use approved credentials, enable MFA where appropriate, and review Supabase policies before storing real student information.

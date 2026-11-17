# recorrido_rosario

Flutter application for public route viewing and staff tracking.

## Admin dashboard setup

The admin dashboard and live map features require the database migration in
`supabase/migrations/20261110123000_admin_dashboard.sql`.
Tracker account assignment also requires
`supabase/migrations/20261116114000_tracker_email_assignment.sql` and
`supabase/migrations/20261116115500_admin_tracker_email_lookup.sql`.
Fraternity logo uploads require
`supabase/migrations/20261116121000_fraternity_logo_storage.sql`.
To enforce one tracker assignment per fraternity, also apply
`supabase/migrations/20261117160000_one_tracker_per_fraternity.sql`.
Tracker unassignment from the dashboard requires
`supabase/migrations/20261117164000_unlink_tracker_from_fraternity.sql`.

Before using the dashboard:

1. Create staff accounts manually in Supabase Authentication. Tracker accounts
   must exist there before you assign them in the dashboard.
2. Keep the initial administrator in `public.app_admins`; do not expose admin
   role assignment from the app.
3. Review existing duplicate active events, trackers, or tracker locations.
   The migration stops with an explanatory error if these conflict with the
   one-active-event, one-active-tracker-per-fraternity, or latest-location
   rules.
4. Run the migrations in timestamp order in the Supabase SQL Editor and verify
   they succeed.
5. In **Rastreadores**, assign the existing Auth account by its email. The
   dashboard links it internally; no Auth UUID or password is entered there.
6. Run the Flutter app and sign in from **Perfil → Acceso para personal** using
   that Auth account's email and password.

The migrations add admin-only policies, route version history, in-app
notifications, update notices, realtime publication, secure tracker assignment
by Auth email, and public-read/admin-write storage for fraternity logos. Route
services and points are read from the route GeoJSON; the admin dashboard no
longer manages a separate services catalog. The app never uses a Supabase
service-role key. Passwords remain managed by Supabase Auth and are never
stored in `trackers`.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

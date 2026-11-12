# recorrido_rosario

Flutter application for public route viewing and staff tracking.

## Admin dashboard setup

The admin dashboard and live map features require the database migration in
`supabase/migrations/20261110123000_admin_dashboard.sql`.

Before using the dashboard:

1. Create staff accounts manually in Supabase Authentication.
2. Keep the initial administrator in `public.app_admins`; do not expose admin
   role assignment from the app.
3. Review existing duplicate active events, trackers, or tracker locations.
   The migration stops with an explanatory error if these conflict with the
   one-active-event, one-active-tracker-per-fraternity, or latest-location
   rules.
4. Run the migration in the Supabase SQL Editor and verify it succeeds.
5. Run the Flutter app and sign in from **Perfil → Acceso para personal**.

The migration adds admin-only policies, route version history, in-app
notifications, update notices, and realtime publication. The app never uses a
Supabase service-role key. Tracker accounts are created in Supabase Auth; the
dashboard only assigns and manages their tracker records.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

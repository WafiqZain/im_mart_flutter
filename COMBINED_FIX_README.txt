IM MART COMBINED - BUILD/ROLE FIX
=================================

This package fixes the combined student/admin source without changing the Supabase schema.

Fixes:
1. Added font_awesome_flutter dependency required by the admin WhatsApp UI.
2. Removed stale generated build caches (.dart_tool/build/android/.gradle) from the package.
3. Fixed admin dashboard compile issue caused by using `mounted` inside a StatelessWidget.
4. Restored real Supabase-backed admin statistics/student lists from the Phase 5 approval implementation.
5. Restored Phase 5 RPC actions:
   - admin_approve_student
   - admin_reject_student
   - admin_return_student_to_pending
6. Corrected role/profile lookup from the nonexistent `students` table to `profiles`.
7. Updated unified login/session logic so both approved admins and approved+verified students can sign in.
8. Splash/session routing now supports both roles.
9. No new SQL migration is required if phase5_admin_approval.sql has already been run.

After extracting, run:
flutter clean
flutter pub get
flutter run

Important:
Do not copy .dart_tool or build folders between project copies.

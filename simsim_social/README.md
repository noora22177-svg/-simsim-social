# Simsim Social (Flutter)

Arabic RTL social app starter with a dark black / purple / pink theme.

## Included screens and actions
- Phone + password sign-in and account registration through Supabase Auth.
- Main vertical media feed; loads published posts from Supabase and falls back to sample preview cards.
- Pick and upload an image/video file to the `posts` Storage bucket and create a post row.
- Friends search by username and follow action.
- Inbox list and direct-message conversation screen.
- Profile page with My Posts, profile visitor list, settings, and sign out.
- Edit/delete own posts; open comments; add, edit, and delete own comments.
- Profile visit recording when selecting a search result, with a privacy switch to disable visits.
- Like and bookmark actions for database-backed posts.

## Live broadcasting (Agora scaffold)
- A LIVE option is available from the center (+) button.
- The live screen includes front/back camera switching, torch, microphone mute, and simple color overlays.
- Real multi-viewer broadcasting uses Agora RTC. Add your Agora App ID at build time; use a temporary test token only for development. Do not commit production tokens.
- Build example: `flutter run --dart-define=AGORA_APP_ID=YOUR_APP_ID --dart-define=AGORA_TOKEN=YOUR_TEMP_TOKEN --dart-define=AGORA_CHANNEL=simsim-live-room`
- If your Agora project has App Certificate enabled, generate short-lived RTC tokens on a trusted server; never generate or embed production tokens in the mobile app.
- Android platform files are not included in this source starter. Create/restore the Android runner with `flutter create --platforms=android .`, then verify the generated manifest contains CAMERA, RECORD_AUDIO, and INTERNET permissions. Test camera/microphone permissions on a real device.
- The current filter controls are local color overlays, not face-tracking beauty effects. Viewer counts, chat, gifts, recording, and moderation are not implemented in this starter.

## Setup
1. Install Flutter stable and Android tooling.
2. Create a Supabase project. Enable Phone authentication and configure an SMS provider/template.
3. In Supabase SQL Editor, run `supabase/schema.sql`.
4. Ensure the `posts` Storage bucket exists (the SQL creates it as public for media reads).
5. Run:

```bash
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
```

For a release APK:

```bash
flutter build apk --release --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
```

## Important implementation notes
- Social login buttons are informational until Google/Apple OAuth providers and redirect URLs are configured.
- SMS sign-up may require OTP confirmation depending on Supabase Auth settings.
- The feed currently renders media URLs as image previews; video playback needs a video player integration before production use.
- Profile visitor rows currently show visitor IDs, not public display names.
- Configure Storage policies and review RLS before production deployment. The sample bucket is public for straightforward media display.
- Run `flutter analyze` and test on a real Android device before publishing. This environment did not have Flutter/Dart installed, so a Flutter build/analyzer run could not be performed here.


## Verification status
- Fixed a Dart compile-time reference in the profile screen (`widget.backendConfigured` in a StatelessWidget).
- SQL policies in the base schema are made re-runnable with `drop policy if exists` before creation.
- This workspace does not contain Flutter or Dart executables, so `flutter pub get`, `flutter analyze`, and APK compilation have **not** been run here. Do not treat this archive as a verified error-free release until those commands pass in a Flutter environment.

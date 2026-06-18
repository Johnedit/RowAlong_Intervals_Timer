# Workout Filming Timer

A Flutter app for displaying interval timing while filming rowing/bike
workout videos.

## Setup in Android Studio

1. Create a new Flutter project (or use your existing one).
2. Copy the `lib/` folder from this download into your project, replacing
   the default `lib/main.dart`.
3. Add the one dependency this app needs — open `pubspec.yaml` and add
   under `dependencies:`:

   ```yaml
   dependencies:
     flutter:
       sdk: flutter
     shared_preferences: ^2.2.2
   ```

4. Run `flutter pub get`.
5. Run the app.

## How it works

- Tap the **settings cog** (top right) to build your workout: tap **+** to
  add an interval, fill in Duration (HH / MM / SS), SPM, and Intensity for
  each, drag the handle to reorder, and tap the **check mark** to save.
- Back on the main screen:
  - **Left half** — big green countdown for the current interval, with its
    SPM/intensity below, and an interval counter (e.g. "Interval 2 / 6").
  - **Top right** — the next interval's time and details.
  - **Bottom right** — the interval after that.
- Controls along the top: **reset**, **play/pause**, **skip to next
  interval**, **settings**.
- Once started, intervals advance automatically and continuously — no
  need to touch the screen between intervals. When the last interval
  finishes, it shows "WORKOUT COMPLETE".
- Your workout is saved on the device, so it's still there next time you
  open the app.

## Notes for next iterations

A few things worth deciding later, once you've used v1 for a shoot or two:
- Should SPM/Intensity become structured fields (e.g. a number + a
  dropdown of easy/tempo/max) instead of free text?
- Do you want a way to duplicate an interval (handy for repeated
  intervals like "4x 2min on / 1min off")?
- Any value in a subtle progress bar across the bottom showing overall
  workout position?

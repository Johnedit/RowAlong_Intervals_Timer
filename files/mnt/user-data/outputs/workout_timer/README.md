# Workout Filming Timer

A Flutter app for displaying interval timing while filming rowing/bike
workout videos.

## Setup in Android Studio

1. Create a new Flutter project (or use your existing one).
2. Copy the `lib/` folder from this download into your project, replacing
   the default `lib/main.dart`.
3. Add the dependencies this app needs. Rather than typing exact version
   numbers into `pubspec.yaml` (which can go stale — this already caused
   one bug when `file_picker`'s API changed between versions), run these
   from your project root so pub fetches whatever's current:

   ```
   flutter pub add shared_preferences
   flutter pub add file_picker
   flutter pub add wakelock_plus
   flutter pub add http
   ```

4. Run `flutter pub get`.
5. Open `android/app/src/main/AndroidManifest.xml` and add the internet
   permission as a child of `<manifest>` (a sibling of `<application>`),
   needed for the web import feature:

   ```xml
   <uses-permission android:name="android.permission.INTERNET" />
   ```

6. Run the app.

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

## Importing a workout from CSV

In Settings, tap the **upload icon** (top left of the action row) to pick
a `.csv` file from your device and load it as the workout, replacing
whatever's currently in the list. You'll still need to tap **Save**
afterward to keep it.

CSV format — one row per interval, three columns:

```
duration,spm,intensity
0:30,,Lead in
5:00,,Easy Spin Warmup
2:00,,Hard Grind
```

- **duration**: `M:SS` or `H:MM:SS`
- **spm**: free text, can be left blank
- **intensity**: free text, can be left blank
- The header row is optional — it's skipped automatically if present.
- Repeats (e.g. "3x (...)") aren't understood by the app itself; expand
  them into individual rows when building the CSV (ask Claude to do this
  conversion for you from your shorthand notation).

A sample file built from one of your workouts is included at
`sample_workouts/lead_in_grind_sprint.csv`.

## Importing a workout from the web

In Settings, tap the **cloud icon** (leftmost in the action row) to
browse workouts saved via the RowAlong Timer Workouts web app at
`rowalong.com/timerworkouts`. Tapping a workout in the list downloads
and loads it — same CSV format as above under the hood, so the same
duration/spm/intensity rules apply. As with local CSV import, you still
need to tap **Save** afterward to keep it.

The workflow: build a workout, ask Claude to convert your shorthand into
the CSV format, paste it into the web page at rowalong.com to save it,
then pull it into the app from anywhere without needing a cable or file
transfer. The web app itself (a separate small project) handles the
add/edit/delete side — see its own README for deployment details.

If the list fails to load, check that the phone/tablet has internet
access and that `rowalong.com/timerworkouts` is actually live.

## Notes for next iterations

A few things worth deciding later, once you've used v1 for a shoot or two:
- Should SPM/Intensity become structured fields (e.g. a number + a
  dropdown of easy/tempo/max) instead of free text?
- Do you want a way to duplicate an interval (handy for repeated
  intervals like "4x 2min on / 1min off")?
- Any value in a subtle progress bar across the bottom showing overall
  workout position?

## Troubleshooting: keyboard doesn't appear on tap (Pixel Tablet etc.)

Some Android tablets suppress the on-screen keyboard automatically when
the OS thinks a hardware keyboard or input accessory (e.g. a dock or
Bluetooth peripheral) is connected. The settings fields now explicitly
force the keyboard to show on tap, which fixes this in most cases. If it
still doesn't appear, check **Settings > System > Languages & input >
On-screen keyboard** and make sure it isn't set to hide when a physical
keyboard is detected.

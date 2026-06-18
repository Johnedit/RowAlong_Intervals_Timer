# RowAlong Timer Workouts (web app)

A small PHP web app for saving workouts and listing them for import into
the RowAlong Timer Android app. No database needed — workouts are stored
in a JSON file on the server.

## Deploying to rowalong.com

1. In your hosting's File Manager (or via FTP), create a folder at
   `public_html/timerworkouts/` (so the site ends up at
   `www.rowalong.com/timerworkouts/`).
2. Upload these files into that folder, keeping the structure:

   ```
   timerworkouts/
     index.html
     api.php
     data/
       .htaccess
       workouts.json
   ```

3. Make sure the `data/` folder is writable by PHP. On most cPanel
   hosting this works automatically since PHP runs as your account; if
   you get a "could not save" error, set permissions on `data/` to `755`
   (or `775`) via File Manager.
4. Visit `https://www.rowalong.com/timerworkouts/` in a browser. You
   should see an empty list and a **+ New Workout** button.

## Using it

- **+ New Workout**: enter a name and paste the CSV (the same format
  used for local import — `duration,spm,intensity`, one row per
  interval). Ask Claude to convert your shorthand workout notation into
  this format first, same as before.
- **Edit** / **Delete** on any saved workout to update or remove it.
- The app's "Import from Web" screen reads from this same list.

## A note on access

This page and its API are not password-protected, by request — anyone
who has the URL can view, add, edit, or delete workouts. Since this is
just interval timing data (no personal info), that's a reasonable
trade-off for keeping setup simple. If you ever want to lock it down,
the simplest option is cPanel's built-in "Directory Privacy" /
password-protect-directory feature on the `timerworkouts` folder — let
me know if you'd like help wiring that up later.

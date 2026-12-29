# Updating the CRM on your VPS

Is there a new version? Updating is **a single command**. You don't need to know whether the change
is in the code, in the database or in both: the command takes care of everything, in the right
order, with an automatic backup before it touches anything.

> **Medbandhu note:** updates come from this repository's own releases and images
> (`ghcr.io/techiemithlesh/...`). Version numbers and links below that mention DeskcommCRM are the history
> of the original project.

## From the screen (without SSH)

When there is a new version, the bottom of the side menu shows **"New version"** (only to the
server's owner), and **Settings › Update** shows what changes, backs up the database and follows
each phase until the CRM is back. The screen only **records the request**; the agent that the
installer left on the server does the work. If the installation's `.env` (the installation file, at
the project root) has a maintenance window, `SYSTEM_UPDATE_WINDOW`, for example `*/5 2-5 * * *`,
read in the time zone `SYSTEM_UPDATE_WINDOW_TZ`, a request made outside it **waits**: the screen
says the update is scheduled for the window, the request stays pending and runs by itself when the
window opens. It isn't lost and doesn't need to be made again.

If `SYSTEM_UPDATE_IDLE_MINUTES` is set (for example `30`), the update also waits until the CRM has
been unused for that long: recent messages, human actions and conversations in progress (a message
in the queue or an AI turn) postpone the start, and the reason appears in the agent's log and on the
screen. If the window passes without the request starting, the agent records it and tries to tell
the responsible person on the WhatsApp set in `SYSTEM_UPDATE_WHATSAPP_TO` and
`SYSTEM_UPDATE_WHATSAPP_CHANNEL_ID`, using the same path as the CRM's other alerts.

## Scheduling the update for a day and time

Prefer to update outside working hours? In **Settings › Update**, when there is a new version, the
**"Schedule update"** block (only for the server's owner, with two-step verification up to date)
lets you choose the start date and time. The screen uses your browser's time zone and says which one
it is; the time must be between **30 minutes and 30 days** from now.

- **When it starts.** The update starts within 5 minutes after the chosen time, because the server's
  agent checks for requests every 5 minutes. If the `.env` has a maintenance window
  (`SYSTEM_UPDATE_WINDOW`), the update only starts when that window opens, and the notice to users
  shows the time given by the window.
- **30-minute limit.** If the update doesn't start within 30 minutes after the chosen time (for
  example, because the server was off), it no longer starts by itself: the screen says the time has
  passed, and you choose a new time or cancel. This way it never starts long after the time users saw
  in the notice.
- **Which version.** The version available when you schedule is the one installed. If a newer one
  comes out, the screen tells you; to install it, cancel and schedule again. If at the set time that
  version (or a newer one) is already installed, the schedule is dropped without updating anything.
- **Changing or canceling.** Until the update starts, **"Change time"** changes only the time and
  keeps the version, and **"Cancel scheduled update"** undoes it. After it starts, the panel follows
  the progress as usual and it can't be canceled. Any request made with the screen's other buttons
  (**"Update now"**, **"Go back to the previous version"** or **"Force update"**) drops the schedule,
  so it doesn't later reinstall a version you just left.
- **Who scheduled it.** If the person who scheduled it stops being a platform administrator before
  the time, the schedule is dropped and recorded in the audit.
- **When something is late.** The screen shows the reason when the start is postponed (the server
  hasn't confirmed the services are running yet, couldn't compare versions, another update is in
  progress or an extension is being prepared). A customised installation can't schedule: it needs to
  reconcile its changes first.
- **What users see.** All users of all organizations see a **"Maintenance notice"** when they log in
  or reload the page, saying when the update is scheduled and that it should take 15 to 30 minutes.
  The notice appears once per session; people already using the system when the schedule is created
  see only the banner. The banner at the top, which each person can close, stays until the update
  ends and says when it is about to start and when it is in progress. Neither shows the version or
  who scheduled it, and both disappear about a minute after canceling. Someone in a support session
  sees only the banner.

## What to do

Log in to your server (the same SSH access you used to install), go to the project folder and run:

```bash
bash hostgator-setup-kit/update.sh
```

That's it. Leave it running; it takes a few minutes. At the end it says the update finished and the
app is up and healthy. If it says you are **already on the latest version**, there was nothing new to
download and everything is fine.

## What the command does (underneath)

1. Checks whether there really is a new version.
2. **Backs up the database**, the safety net, before touching anything.
3. Downloads the new code.
4. Updates the database (also repairing by itself conversations left messy by old versions).
5. Downloads the new version of the application and restarts it.
6. Checks that the CRM is back up.

## If you change the image yourself

This is for anyone who publishes the CRM image with Docker Swarm, Portainer, Kubernetes or similar,
**without running `update.sh`**. If you update from the screen or with `update.sh`, skip this part:
the database is updated together.

**Changing only the image doesn't update the database.** The symptom: the app starts,
`/api/v1/health` answers 200, but some screens give **error 500**, because the database lacks a
column, table or function the new version uses. If you are already in that state, the steps below,
with the version that is running, are the fix.

For each version, **before starting the new image**:

1. **Download the `baseline.sql` of the same version as the image.** Image `1.2.3` uses the tag
   `v1.2.3`. Replace `vX.Y.Z` with yours:

   ```bash
   git clone --depth 1 --branch vX.Y.Z https://github.com/techiemithlesh/Hospital-Automation.git deskcomm-vX.Y.Z
   cd deskcomm-vX.Y.Z
   ```

2. **Enter the database owner's connection:** `SUPABASE_DB_ADMIN_URL` if you set it; otherwise
   `SUPABASE_DB_URL`. If the database is only reachable through a Docker network, add
   `--network <network-name>` right after `docker run --rm` in the next commands.

   ```bash
   export DB_URL='postgresql://...'
   ```

3. **Make the backup** and only continue if `backup ok` appears. The file contains your clients'
   data: keep it somewhere safe.

   ```bash
   (umask 077; docker run --rm postgres:17-alpine pg_dump "$DB_URL" --no-owner --no-privileges > backup-before.sql) && echo "backup ok"
   ```

4. **Stop the CRM** (`app`, `worker` and `scheduler`). With it running, the database can lock halfway
   and leave an access rule out. On your own Supabase, also stop `rest`, `realtime` and `studio`, and
   start them again after step 5.

5. **Re-apply the database:**

   ```bash
   docker run --rm postgres:17-alpine psql "$DB_URL" -c "create extension if not exists vector with schema public; create extension if not exists citext with schema public; create extension if not exists pg_trgm with schema public;"

   docker run --rm -v "$PWD/supabase/baseline.sql:/b.sql:ro" postgres:17-alpine psql "$DB_URL" -q -f /b.sql > baseline.log 2>&1 && echo "reached the end"

   grep -iE 'ERROR|FATAL' baseline.log | grep -viE 'already exists|multiple primary keys|multiple default values|is already a member|already a partition'
   ```

   It worked when `reached the end` appears **and** the last command shows nothing. Don't add
   `ON_ERROR_STOP`: in an existing database the "already exists" errors are expected, and the option
   would stop the file before the new parts. If `deadlock detected` or a dropped connection appears,
   run the second command again: re-applying is safe. `must be owner` or `permission denied` means the
   connection in step 2 isn't the database owner's. Any other error: don't start the new image, keep
   `baseline.log` and ask for help.

6. **Start the new image**, with all the CRM images you use on the same version.

## Normal things you may see (don't worry)

- **Many lines with "already exists" / "multiple primary keys"** during the database part: **expected
  and harmless**; those things already existed. The command filters this noise and, if all is well,
  says the database was updated.
- If the database is busy because the CRM is working, the command **applies it again by itself** (up
  to 3 passes) and shows what it had to redo. This is normal.
- If it warns that **there were database messages that are NOT the expected ones**, pay attention: the
  app probably still works, but keep the message. When the database **doesn't end clean**, the **end**
  of the output says what to do, and it depends on the cause:
  - **database busy or out of reach:** repeat the update at a quiet time, with the command the screen
    shows (`bash hostgator-setup-kit/update.sh --to <version> --force`);
  - **permission** (`must be owner`, `permission denied`): repeating doesn't help, because the
    connection in `.env` isn't the database owner's. Set `SUPABASE_DB_ADMIN_URL` and repeat;
  - **anything else:** keep the message and ask for help.
  The backup made before the update does **not** go back over the database in use: `restore.sh` only
  restores into an empty database (see `hostgator-setup-kit/README.md`). If you need the database as
  it was, ask for help.

- **A line saying WAHA was updated to `devlikeapro/waha:latest-2026.11.1`** (or
  `noweb-arm-2026.11.1` on ARM64): the update changed the WhatsApp-by-QR-Code version that the
  installer itself had written in `.env`. This is expected. Version 2026.10.1 connected and sent but
  stopped receiving messages; 2026.11.1 fixes that. The numbers' sessions stay in the same volume; if
  a number asks for the QR Code again, just scan it on the Channels screen. If you chose another WAHA
  image (WAHA Plus, or a version set by hand), the update doesn't touch it: check with
  `grep '^WAHA_IMAGE=' .env` and, if it is 2026.10.1, change it to 2026.11.1.

## Updating with clients using the system

With clients using the CRM, updating on the day a version comes out is the risk most worth reducing:
there has been a faulty version that left screens with errors until the fix came out. What follows
**reduces** the risk. It doesn't remove it.

### 1. Don't update on the day a version comes out

**Recommendation: wait until the version has been out for 3 days.** This is not a guarantee. The
original project publishes versions very often (see the
[releases page](https://github.com/melgarafael/DeskcommCRM/releases)). In a real case, in November
2026, [v1.118.0](https://github.com/melgarafael/DeskcommCRM/releases/tag/v1.118.0) came out with a
fault: the first report ([#4967](https://github.com/melgarafael/DeskcommCRM/issues/4967)) appeared
about 5 hours after publishing, and the version named in the issue as the fix,
[v1.120.1](https://github.com/melgarafael/DeskcommCRM/releases/tag/v1.120.1), came out about 33 hours
after it. Three days covers that comfortably, but it is a single case. The weekly `crontab` schedule
in the Tips installs the newest version without waiting: with clients using the system, prefer the
step below.

### 2. Choose the version and update to it

1. On the releases page, take the newest one that is already 3 days old. Read its notes and those of
   the later ones: look for **⚠️ Requer atenção** ("needs attention": something to do first) and
   whether a later one fixes the one you chose.
2. Write down the version you have today, in case you need to go back: run
   `bash hostgator-setup-kit/healthcheck.sh` and look for `"version"` in the text.
3. Update, saying the destination. Replace `vX.Y.Z` with the chosen number, with the `v` in front:

   ```bash
   bash hostgator-setup-kit/update.sh --to vX.Y.Z
   ```

At the end it says the update finished and the app is healthy. Without `--to`, the script installs
the latest published version right away. For a number that doesn't exist, it says it doesn't know the
version and touches nothing. For a number older than the installed one, it refuses and shows the
command with `--force`.

### 3. Before updating

The kit already does this by itself: checks disk space and whether the version's images exist (if
not, it refuses and nothing is stopped); makes a **backup** of the database and of the WhatsApp
sessions in `backups/` before touching anything (if that fails, the update from the screen stops and
the terminal asks whether to continue without a backup); and downloads the new version with the CRM
running, stopping it only for the database. During that time, anyone who opens the system sees a
maintenance notice.

By hand, it is worth **choosing a time with no conversations** (from the terminal, `update.sh` waits
for no one; waiting for a window and for idle time, described at the start of this guide, only
happens from the screen) and copying the most recent backup off the VPS, which the kit doesn't do.

### 4. Afterwards: five minutes of checking

1. **The app answers.** Log in to the CRM and run `bash hostgator-setup-kit/healthcheck.sh`: look for
   the line saying the app is healthy (`healthy`). `degraded` means some service is out, such as
   WhatsApp.
2. **WhatsApp is still connected.** See the **Channels** screen; if a number asks for the QR Code,
   scan it.
3. **A test conversation gets a reply.** Send a message from your phone to the connected number and
   see the agent reply, within the channel's reply hours (outside them, the reply is postponed on
   purpose).

### 5. If it breaks

**By itself, only if the app goes down.** If it doesn't start at the end of the update, the script
brings back the previous version. And for 2 hours afterwards, the server checks the app every 5
minutes: if it is down in two checks in a row, it goes back by itself (`healthcheck.sh` says whether
this agent is on). An app that opens but works wrongly (a conversation without a reply, a screen with
an error) triggers nothing: that is what the five minutes above are for.

**By hand**, replacing `vX.Y.Z` with the version you wrote down in step 2:

```bash
bash hostgator-setup-kit/update.sh --to vX.Y.Z --force
```

`--force` allows going back in time; it makes a backup first, as in an update. Going back changes the
application's version, but **doesn't undo what the update changed in the database**, and `restore.sh`
isn't for that: it only restores into an **empty** database, never over the one in use. If you need
the database as it was, ask for help before trying.

### 6. From the screen or the terminal

- **From the screen** installs the newest published version, on click or at the scheduled time. It
  doesn't let you choose another, and **Go back to the previous version** only returns to the version
  you came from.
- **From the terminal** is the only way to choose the version (`--to`) and to go back to one other
  than the immediately previous. Backup and automatic return work in both: the screen runs the same
  `update.sh`.

## Tips

- **When to run it?** Whenever a new version is announced (with clients using the system, first read
  "Updating with clients using the system"). Running it when there is nothing new does no harm.
- **Automatic (optional):** you can schedule it every week. Run `crontab -e` and add (replace the
  path with your project's folder):
  ```
  0 4 * * 0  cd /path/to/deskcommcrm && bash hostgator-setup-kit/update.sh
  ```
  This updates every Sunday at 4 am, with an automatic backup.
- **Something strange?** Run `bash hostgator-setup-kit/healthcheck.sh` to see the state of everything
  at once.

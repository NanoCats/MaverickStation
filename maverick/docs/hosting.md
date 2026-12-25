# Hosting from a home PC (Local MicroDB)

Local MicroDB runs the game with a real SQL database that lives in the repo folder. Bans, notes, round IDs, playtime, polls, the library and achievements all work as on a dedicated server, and the whole setup moves to a real server later with one pack file.

## What is inherited and what is Maverick's

- **TG:** the database subsystem, the round table and every SQL feature. TG's ezdb tool (`tools/ezdb/`) downloads a portable MariaDB, writes `config/ezdb.txt` and installs the schema. The game starts the database when it first connects.
- **Skyrat and Bubber:** their extra tables (`SQL/skyrat_schema.sql`, `SQL/bubber_schema.sql`), which ezdb installs, and Skyrat's multiserver columns.
- **Maverick:**
  - `modular_~maverick/code/controllers/subsystem/dbcore_local_host.dm`: quotes the daemon path, waits for the database before asking for a round ID, keeps it running between rounds.
  - `tools/ezdb/steps/maverick_local_host.py`: keeps the paths right if the folder moves, keeps the database closed to the network, records the schema version the game expects.
  - `tools/microdb/`: host, backup, restore, pack, unpack, stop and rounds commands.
  - `HOST_SERVER.cmd`: hosts a game night in one double-click.
  - Small `MAVERICK EDIT` changes in ezdb and `tools/bootstrap/python_.ps1`, so nothing is written outside the repo folder.

## Where everything lives

All of it is in the repo folder and ignored by git.

| Path | What |
|------|------|
| `db/bin/` | MariaDB program files |
| `db/data/` | the database itself |
| `db/backups/` | database backups (the newest 20 are kept) |
| `db/packs/` | pack files for moving the server |
| `db/mariadb.log` | MariaDB's own log |
| `config/ezdb.txt` | database login (random password) |
| `tools/bootstrap/.cache/` | the Python the tools run on, and its download cache |

Do not run a git command that cleans ignored files (`git clean -x`). It deletes `db/` with the database in it.

## First time

1. Double-click `tools\ezdb\ezdb.bat`. It downloads MariaDB 10.11.2 (about 80 MB) from mariadb.org, makes a random password and creates every table. When it says `Done!`, press a key.
2. In Dream Daemon, set Security to **Trusted**. The game starts the database through a shell command, and BYOND only allows that in trusted mode. `RUN_SERVER.cmd` and `HOST_SERVER.cmd` already run it trusted.

## A game night

Double-click `HOST_SERVER.cmd`. It:

1. checks the database, applies any schema update from an upstream sync, and fixes its paths if the folder moved;
2. starts the database and backs it up;
3. builds and runs the server on port 1337 (the same as `RUN_SERVER.cmd`);
4. when you close Dream Daemon, backs the database up again and stops it.

The database also starts by itself if you run the server another way (`RUN_SERVER.cmd` or Dream Daemon directly). It then keeps running after Dream Daemon closes. Stop it with `tools\microdb\stop_database.bat`.

The database only listens on 127.0.0.1. Never forward its port (1338) on the router.

## Letting players in

- **Admins:** `config/admins.txt` (`ckey = rank`). `ADMIN_LEGACY_SYSTEM` is on in `config/config.txt`, so admins come from that file, not the database.
- **Hub listing:** uncomment `HUB` in `config/config.txt`.
- **Router:** forward TCP port 1337 to the hosting PC. Windows asks to allow Dream Daemon through the firewall the first time; allow it.
- **Risks of a home connection:** players can see the host's IP address, and a hostile player can flood the connection for a while. Turn off sleep, and pause Windows Update, for the night.

## Backups and restore

| Tool | Does |
|------|------|
| `tools\microdb\backup.bat` | saves a backup to `db/backups/` |
| `tools\microdb\restore.bat` | loads the newest backup. Drop a `.sql` file on it to load that one. It backs up the current database first. |
| `tools\microdb\rounds.bat` | lists the last ten rounds with map, station, result and how each ended |

## Moving to another PC or a real server

1. On the old PC: `tools\microdb\pack.bat`. It writes `db/packs/maverick-pack-<date>.zip` with the database, the `data/` folder (player saves, paintings, photos and other saved items) and `config/`. Logs and `config/ezdb.txt` are left out. Add `--with-logs` from a command line to keep logs.
2. On the new PC: clone the repo, run `tools\ezdb\ezdb.bat` once, then drop the pack on `tools\microdb\unpack.bat`. It backs up what it replaces to `db/backups/` first.
3. On a dedicated server with its own MariaDB or MySQL: import `database.sql` from the pack (`mariadb -u <user> -p < database.sql`), point `config/dbconfig.txt` at that server, and copy `data/` and `config/` from the pack into the game folder (with TGS, into the instance's game and configuration folders).

## When something is wrong

- **No round ID, or "failed to connect" in `data/logs/.../sql.log`:** check that Dream Daemon runs trusted, then read `db/mariadb.log`.
- **"Database schema doesn't match":** run `tools\ezdb\ezdb.bat` (or `HOST_SERVER.cmd`). It applies changelog updates and records the version the game expects.
- **Moved or renamed the repo folder:** run `tools\ezdb\ezdb.bat` once. It updates `config/ezdb.txt` and `db/data/my.ini`.

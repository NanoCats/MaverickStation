"""
Local MicroDB: the commands that run a home-hosted MaverickStation on TG's ezdb database.

Everything lives in the repo folder: MariaDB in db/bin, its data in db/data, backups in
db/backups, packs in db/packs, the login in config/ezdb.txt. See maverick/docs/hosting.md.
"""
import argparse
import datetime
import json
import os
import pathlib
import shutil
import subprocess
import sys
import time
import zipfile

from ezdb.ezdb.changes import get_code_version
from ezdb.ezdb.config import read_config
from ezdb.ezdb.mysql import client_arguments, is_daemon_ready, start_daemon, wait_for_daemon
from ezdb.ezdb.paths import get_config_path, get_db_path, get_mariadb_admin_path, get_mariadb_client_path, get_mariadb_dump_path, get_root_path
from ezdb.steps import STEPS

DEFAULT_DB_PORT = 1338
DEFAULT_KEEP = 20
# Logs are kept by date already and can be large, so packs leave them out unless asked.
LOG_FOLDERS = ("data/logs", "data/picture_logs", "data/public")
NEVER_PACKED = ("config/ezdb.txt",)

def backups_path() -> pathlib.Path:
    return get_db_path() / "backups"

def packs_path() -> pathlib.Path:
    return get_db_path() / "packs"

def timestamp() -> str:
    return datetime.datetime.now().strftime("%Y%m%d-%H%M%S")

def require_config():
    config = read_config()
    if config is None:
        sys.exit("No local database yet. Run HOST_SERVER.cmd or tools/ezdb/ezdb.bat first.")
    return config

def setup(port = DEFAULT_DB_PORT):
    """Runs ezdb: downloads and installs MariaDB the first time, then repairs paths and applies schema updates."""
    steps_args = argparse.Namespace(port = port)
    for step in STEPS:
        if step.should_run():
            step.run(steps_args)
    ensure_running()

def ensure_running():
    require_config()
    start_daemon()
    if not wait_for_daemon(5):
        sys.exit(f"The local database is not answering. See {get_db_path() / 'mariadb.log'}")

def backup(label = "manual", keep = DEFAULT_KEEP) -> pathlib.Path:
    config = require_config()
    ensure_running()
    folder = backups_path()
    folder.mkdir(parents = True, exist_ok = True)
    database = config["FEEDBACK_DATABASE"]
    target = folder / f"{database}-{timestamp()}-{label}.sql"
    subprocess.run(
        [
            str(get_mariadb_dump_path()),
            *client_arguments(config),
            "--default-character-set=utf8mb4",
            "--single-transaction",
            "--routines",
            "--triggers",
            "--events",
            "--databases",
            database,
            f"--result-file={target}",
        ],
        check = True,
    )
    print(f"Database backup: {target.relative_to(get_root_path())}")
    prune_backups(keep)
    return target

def prune_backups(keep):
    dumps = sorted(backups_path().glob("*.sql"), key = lambda path: path.stat().st_mtime, reverse = True)
    for old in dumps[keep:]:
        old.unlink()

def latest_backup():
    dumps = sorted(backups_path().glob("*.sql"), key = lambda path: path.stat().st_mtime, reverse = True)
    return dumps[0] if dumps else None

def load_dump(dump: pathlib.Path):
    config = require_config()
    with open(dump, "rb") as source:
        subprocess.run(
            [str(get_mariadb_client_path()), *client_arguments(config), "--default-character-set=utf8mb4"],
            stdin = source,
            check = True,
        )

def restore(dump = None):
    ensure_running()
    dump = pathlib.Path(dump) if dump else latest_backup()
    if dump is None or not dump.exists():
        sys.exit("No backup to restore. Backups live in db/backups.")
    print(f"Restoring {dump.name}")
    backup("before-restore")
    load_dump(dump)
    print("Restore finished.")

def stop():
    config = read_config()
    if config is None or not is_daemon_ready():
        print("The local database is not running.")
        return
    subprocess.run([str(get_mariadb_admin_path()), *client_arguments(config), "shutdown"], check = True)
    deadline = time.monotonic() + 30
    while is_daemon_ready() and time.monotonic() < deadline:
        time.sleep(0.5)
    print("The local database has stopped.")

def _query(sql):
    from ezdb.ezdb.mysql import open_connection
    from contextlib import closing
    config = require_config()
    with open_connection() as connection:
        with closing(connection.cursor()) as cursor:
            cursor.execute(f"USE {config['FEEDBACK_DATABASE']}")
            cursor.execute(sql)
            return cursor.fetchall()

def rounds(count = 10):
    ensure_running()
    rows = _query(
        "SELECT id, initialize_datetime, start_datetime, end_datetime, shutdown_datetime, map_name, station_name, game_mode_result, end_state "
        f"FROM `round` ORDER BY id DESC LIMIT {int(count)}"
    )
    if not rows:
        print("No rounds recorded yet.")
        return
    for row in rows:
        (round_id, initialized, started, ended, shutdown, map_name, station, result, end_state) = row
        state = end_state or ("never shut down" if not shutdown else "unknown")
        print(f"Round {round_id}: {initialized}  map {map_name or '?'}  station {station or '?'}  result {result or '?'}  end {state}")

def _pack_entries(with_logs):
    root = get_root_path()
    for folder in ("data", "config"):
        base = root / folder
        if not base.exists():
            continue
        for path in base.rglob("*"):
            if not path.is_file():
                continue
            relative = path.relative_to(root).as_posix()
            if relative in NEVER_PACKED:
                continue
            if not with_logs and any(relative == logs or relative.startswith(logs + "/") for logs in LOG_FOLDERS):
                continue
            yield path, relative

def pack(output = None, with_logs = False) -> pathlib.Path:
    dump = backup("pack")
    folder = packs_path()
    folder.mkdir(parents = True, exist_ok = True)
    target = pathlib.Path(output) if output else folder / f"maverick-pack-{timestamp()}.zip"
    manifest = {
        "created": datetime.datetime.now().isoformat(timespec = "seconds"),
        "schema_version": "%d.%d" % get_code_version(),
        "with_logs": with_logs,
    }
    with zipfile.ZipFile(target, "w", zipfile.ZIP_DEFLATED) as archive:
        archive.writestr("pack.json", json.dumps(manifest, indent = 2))
        archive.write(dump, "database.sql")
        for path, relative in _pack_entries(with_logs):
            archive.write(path, relative)
    print(f"Pack: {target}")
    return target

def _safe_member(name):
    path = pathlib.PurePosixPath(name)
    if path.is_absolute() or ".." in path.parts:
        return False
    if name in NEVER_PACKED:
        return False
    return path.parts[0] in ("data", "config") and not name.endswith("/")

def unpack(pack_file, port = DEFAULT_DB_PORT):
    pack_file = pathlib.Path(pack_file)
    with zipfile.ZipFile(pack_file) as archive:
        names = archive.namelist()
        if "pack.json" not in names or "database.sql" not in names:
            sys.exit(f"{pack_file.name} is not a MaverickStation pack.")
        setup(port)
        backup("before-unpack")
        root = get_root_path()
        # Keep a copy of every file the pack is about to replace.
        replaced = [name for name in names if _safe_member(name) and (root / name).exists()]
        if replaced:
            backups_path().mkdir(parents = True, exist_ok = True)
            saved = backups_path() / f"files-before-unpack-{timestamp()}.zip"
            with zipfile.ZipFile(saved, "w", zipfile.ZIP_DEFLATED) as copy:
                for name in replaced:
                    copy.write(root / name, name)
            print(f"Replaced files saved to {saved.relative_to(root)}")
        temporary = backups_path() / "unpack-database.sql"
        with archive.open("database.sql") as source, open(temporary, "wb") as target:
            shutil.copyfileobj(source, target)
        try:
            load_dump(temporary)
        finally:
            temporary.unlink()
        for name in names:
            if not _safe_member(name):
                continue
            destination = root / name
            destination.parent.mkdir(parents = True, exist_ok = True)
            with archive.open(name) as source, open(destination, "wb") as target:
                shutil.copyfileobj(source, target)
    print("Unpack finished.")

def game_command(args):
    if args.game_command:
        return args.game_command
    root = get_root_path()
    if os.name == "nt":
        return f'call "{root / "tools" / "build" / "build.bat"}" server'
    return f'"{root / "tools" / "build" / "build.sh"}" server'

def host(args):
    setup(args.db_port)
    backup("before-host", args.keep)
    print("Local database is ready. Starting the game server. Close Dream Daemon to stop hosting.")
    exit_code = 0
    try:
        exit_code = subprocess.run(game_command(args), shell = True, cwd = get_root_path()).returncode
    except KeyboardInterrupt:
        print("Stopping.")
    finally:
        try:
            backup("after-host", args.keep)
        finally:
            stop()
    return exit_code

def main(argv = None):
    parser = argparse.ArgumentParser(prog = "microdb", description = "Local database tools for a home-hosted server.")
    commands = parser.add_subparsers(dest = "command", required = True)

    host_parser = commands.add_parser("host", help = "Start the database, run the game server, back up and stop when it closes.")
    host_parser.add_argument("--db-port", type = int, default = DEFAULT_DB_PORT)
    host_parser.add_argument("--keep", type = int, default = DEFAULT_KEEP, help = "How many database backups to keep.")
    host_parser.add_argument("--game-command", help = argparse.SUPPRESS)

    setup_parser = commands.add_parser("setup", help = "Install or repair the local database and leave it running.")
    setup_parser.add_argument("--db-port", type = int, default = DEFAULT_DB_PORT)

    backup_parser = commands.add_parser("backup", help = "Save a database backup to db/backups.")
    backup_parser.add_argument("--keep", type = int, default = DEFAULT_KEEP)

    restore_parser = commands.add_parser("restore", help = "Load a database backup (the newest if none is given).")
    restore_parser.add_argument("file", nargs = "?")

    pack_parser = commands.add_parser("pack", help = "Zip the database, data folder and configs to move the server.")
    pack_parser.add_argument("--output")
    pack_parser.add_argument("--with-logs", action = "store_true")

    unpack_parser = commands.add_parser("unpack", help = "Load a pack into this folder.")
    unpack_parser.add_argument("file")
    unpack_parser.add_argument("--db-port", type = int, default = DEFAULT_DB_PORT)

    commands.add_parser("stop", help = "Stop the local database.")

    rounds_parser = commands.add_parser("rounds", help = "List recent rounds.")
    rounds_parser.add_argument("--count", type = int, default = 10)

    args = parser.parse_args(argv)
    if args.command == "host":
        return host(args)
    if args.command == "setup":
        setup(args.db_port)
        print("Local database is ready.")
    elif args.command == "backup":
        backup("manual", args.keep)
    elif args.command == "restore":
        restore(args.file)
    elif args.command == "pack":
        pack(args.output, args.with_logs)
    elif args.command == "unpack":
        unpack(args.file, args.db_port)
    elif args.command == "stop":
        stop()
    elif args.command == "rounds":
        rounds(args.count)
    return 0

import atexit
import mysql.connector
import os
import subprocess
import time
from contextlib import closing
from .config import read_config
from .paths import get_data_path, get_db_path, get_mariadb_client_path, get_mariadb_daemon_path

def open_connection():
    config = read_config()
    assert config["FEEDBACK_PASSWORD"] is not None, "No password found in config file"

    connection = mysql.connector.connect(
        host = "127.0.0.1", # MAVERICK EDIT - always TCP, never a Unix socket
        user = config["FEEDBACK_LOGIN"],
        password = config["FEEDBACK_PASSWORD"],
        port = int(config["PORT"]),
        raise_on_warnings = True,
    )

    connection.autocommit = True

    return closing(connection)

# MAVERICK EDIT BEGIN - shared client arguments, always over TCP to the local daemon
def client_arguments(config):
    return [
        "-u",
        "root",
        "-p" + config["FEEDBACK_PASSWORD"],
        "--protocol=TCP",
        "--host=127.0.0.1",
        "--port",
        config["PORT"],
    ]
# MAVERICK EDIT END

# We use custom things like delimiters, so we can't use the built-in cursor.execute
def execute_sql(sql: str):
    config = read_config()
    assert config is not None, "No config file found"
    assert config["FEEDBACK_PASSWORD"] is not None, "No password found in config file"

    subprocess.run(
        [
            str(get_mariadb_client_path()),
            *client_arguments(config), # MAVERICK EDIT
            "--database",
            config["FEEDBACK_DATABASE"],
        ],
        input = sql,
        encoding = "utf-8",
        check = True,
        stderr = subprocess.STDOUT,
    )

def insert_new_schema_query(major_version: int, minor_version: int):
    return f"INSERT INTO `schema_revision` (`major`, `minor`) VALUES ({major_version}, {minor_version})"

# MAVERICK EDIT BEGIN - daemon arguments and readiness check
def daemon_arguments(config):
    data_path = get_data_path()
    arguments = [
        str(get_mariadb_daemon_path()),
        f"--datadir={data_path}",
        f"--port={config['PORT']}",
        "--bind-address=127.0.0.1",
        f"--log-error={get_db_path() / 'mariadb.log'}",
    ]
    if os.name != "nt":
        arguments += [f"--socket={data_path / 'mysqld.sock'}", f"--pid-file={data_path / 'mysqld.pid'}"]
        if hasattr(os, "geteuid") and os.geteuid() == 0:
            arguments.append("--user=root")
    return arguments

def is_daemon_ready() -> bool:
    try:
        with open_connection():
            return True
    except mysql.connector.Error:
        return False

def wait_for_daemon(timeout_seconds = 60) -> bool:
    deadline = time.monotonic() + timeout_seconds
    while time.monotonic() < deadline:
        if is_daemon_ready():
            return True
        time.sleep(0.5)
    return False
# MAVERICK EDIT END

process = None
def start_daemon():
    global process
    if process is not None:
        return

    config = read_config()
    assert config is not None, "No config file found"

    # MAVERICK EDIT BEGIN - reuse a running daemon, keep its output out of a pipe nobody reads, wait until it answers
    if is_daemon_ready():
        process = False
        return

    print("Starting MariaDB daemon...")

    process = subprocess.Popen(
        daemon_arguments(config),
        stdout = subprocess.DEVNULL,
        stderr = subprocess.DEVNULL,
    )

    atexit.register(process.kill)

    assert wait_for_daemon(), f"MariaDB did not start. See {get_db_path() / 'mariadb.log'}"
    # MAVERICK EDIT END

# Maverick steps for a database hosted from a home PC (Local MicroDB). See maverick/docs/hosting.md.
import re
from contextlib import closing
from ..ezdb.changes import get_changes, get_code_version
from ..ezdb.config import read_config
from ..ezdb.mysql import insert_new_schema_query, open_connection
from ..ezdb.paths import get_config_path, get_data_path, get_mariadb_daemon_path
from .step import Step

def _set_config_line(lines, key, value):
    for index, line in enumerate(lines):
        if line.split(" ", 1)[0].strip() == key:
            lines[index] = f"{key} {value}"
            return
    lines.append(f"{key} {value}")

def _set_ini_line(text, key, value):
    pattern = re.compile(rf"^\s*{re.escape(key)}\s*=.*$", re.MULTILINE)
    if pattern.search(text):
        return pattern.sub(f"{key}={value}", text, count = 1)
    section = re.search(r"^\[mysqld\]\s*$", text, re.MULTILINE)
    if section:
        return text[:section.end()] + f"\n{key}={value}" + text[section.end():]
    return text + f"\n[mysqld]\n{key}={value}\n"

class RepairLocalHost(Step):
    """Keeps config/ezdb.txt and db/data/my.ini pointing at this folder, and the database closed to the network."""
    @staticmethod
    def should_run() -> bool:
        return get_config_path().exists()

    @staticmethod
    def run(args):
        config_path = get_config_path()
        lines = config_path.read_text().splitlines()
        original = list(lines)
        _set_config_line(lines, "DB_DAEMON", str(get_mariadb_daemon_path()))
        _set_config_line(lines, "ADDRESS", "127.0.0.1")
        if lines != original:
            print("Updating config/ezdb.txt for this folder")
            config_path.write_text("\n".join(lines) + "\n")

        ini_path = get_data_path() / "my.ini"
        if not ini_path.exists():
            return
        text = ini_path.read_text()
        updated = _set_ini_line(text, "bind-address", "127.0.0.1")
        if re.search(r"^\s*datadir\s*=", updated, re.MULTILINE):
            updated = _set_ini_line(updated, "datadir", get_data_path().as_posix())
        if updated != text:
            print("Updating db/data/my.ini for this folder")
            ini_path.write_text(updated)

class MatchCodeSchemaVersion(Step):
    """
    Bubber raised DB_MINOR_VERSION without a changelog entry, so a database made from the schema
    files records an older revision than the game expects and every round warns about it.
    When no changelog entry is left to run, record the version the code expects.
    """
    @staticmethod
    def should_run() -> bool:
        return get_config_path().exists()

    @staticmethod
    def run(args):
        config = read_config()
        code_version = get_code_version()
        with open_connection() as connection:
            with closing(connection.cursor()) as cursor:
                cursor.execute(f"USE {config['FEEDBACK_DATABASE']}")
                cursor.execute("SELECT major, minor FROM `schema_revision` ORDER BY `major` DESC, `minor` DESC LIMIT 1")
                current = cursor.fetchone()
                if current is None or tuple(current) >= code_version:
                    return
                pending = [change for change in get_changes() if (change.major_version, change.minor_version) > tuple(current)]
                if pending:
                    print(f"Schema {current[0]}.{current[1]} still has changelog entries to run, leaving the revision alone")
                    return
                print(f"Recording schema version {code_version[0]}.{code_version[1]} (was {current[0]}.{current[1]})")
                cursor.execute(insert_new_schema_query(*code_version))

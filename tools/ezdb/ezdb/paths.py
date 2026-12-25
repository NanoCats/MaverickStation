import os
import pathlib
import shutil

def get_root_path():
    current_path = pathlib.Path(__file__)
    while current_path.name != 'tools':
        current_path = current_path.parent
    return current_path.parent

def get_config_path():
    return get_root_path() / 'config' / 'ezdb.txt'

def get_db_path():
    return get_root_path() / 'db'

def get_data_path():
    return get_db_path() / 'data'

def get_mariadb_bin_path():
    return get_db_path() / 'bin'

# MAVERICK EDIT BEGIN - resolve binaries off Windows too, so the tools can be tested and used on a Linux box
def _mariadb_binary(name):
    if os.name == 'nt':
        return get_mariadb_bin_path() / f'{name}.exe'
    local = get_mariadb_bin_path() / name
    if local.exists():
        return local
    found = shutil.which(name)
    return pathlib.Path(found) if found else local

def get_mariadb_client_path():
    return _mariadb_binary('mariadb')

def get_mariadb_daemon_path():
    return _mariadb_binary('mariadbd')

def get_mariadb_install_db_path():
    return _mariadb_binary('mariadb-install-db')

def get_mariadb_dump_path():
    return _mariadb_binary('mariadb-dump')

def get_mariadb_admin_path():
    return _mariadb_binary('mariadb-admin')

def get_download_path():
    return get_db_path() / '_download'

def get_code_version_path():
    return get_root_path() / 'code' / '__DEFINES' / 'subsystems.dm'
# MAVERICK EDIT END

def get_initial_schema_path():
    return get_root_path() / 'SQL' / 'tgstation_schema.sql'

def get_modular_schema_path():
    return get_root_path() / 'SQL' / 'skyrat_schema.sql'

def get_bubber_schema_path():
    return get_root_path() / 'SQL' / 'bubber_schema.sql'

def get_changelog_path():
    return get_root_path() / 'SQL' / 'database_changelog.md'

from .download_mariadb import DownloadMariaDB
from .install_database import InstallDatabase
from .install_initial_schema import InstallInitialSchema
from .update_schema import UpdateSchema
from .maverick_local_host import MatchCodeSchemaVersion, RepairLocalHost # MAVERICK EDIT

STEPS = [
    DownloadMariaDB,
    InstallDatabase,
    RepairLocalHost, # MAVERICK EDIT
    InstallInitialSchema,
    UpdateSchema,
    MatchCodeSchemaVersion, # MAVERICK EDIT
]

import os
import pathlib
import shutil
import urllib.request
import zipfile
from ..ezdb.paths import get_config_path, get_data_path, get_db_path, get_download_path, get_mariadb_bin_path, get_mariadb_daemon_path, get_mariadb_install_db_path
from .step import Step

# Theoretically, this could use the REST API that MariaDB has to find the URL given a version:
# https://downloads.mariadb.org/rest-api/mariadb/10.11
# MAVERICK EDIT - https instead of http
DOWNLOAD_URL = "https://downloads.mariadb.org/rest-api/mariadb/10.11.2/mariadb-10.11.2-winx64.zip"
FOLDER_NAME = "mariadb-10.11.2-winx64"

temp_extract_path = get_db_path() / "_temp/"

class DownloadMariaDB(Step):
    @staticmethod
    def should_run() -> bool:
        return not get_mariadb_bin_path().exists()

    @staticmethod
    def run(args):
        # MAVERICK EDIT BEGIN - download inside db/ instead of the system temp folder, and always clean up
        if temp_extract_path.exists():
            print("Deleting old temporary extract folder")
            shutil.rmtree(temp_extract_path)

        download_folder = get_download_path()
        os.makedirs(download_folder, exist_ok = True)
        download_file = download_folder / f"{FOLDER_NAME}.zip"

        print("Downloading portable MariaDB...")

        try:
            urllib.request.urlretrieve(DOWNLOAD_URL, download_file)

            print("Extracting...")
            os.makedirs(temp_extract_path, exist_ok = True)
            with zipfile.ZipFile(download_file) as zip_file:
                for file in zip_file.namelist():
                    if file.startswith(f"{FOLDER_NAME}/bin/") and not file.endswith("/"):
                        with zip_file.open(file) as source, open(temp_extract_path / pathlib.Path(file).name, "wb") as target:
                            target.write(source.read())

            print("Moving...")

            temp_extract_path.rename(get_mariadb_bin_path())
        finally:
            if download_folder.exists():
                shutil.rmtree(download_folder)

            if temp_extract_path.exists():
                shutil.rmtree(temp_extract_path)
        # MAVERICK EDIT END

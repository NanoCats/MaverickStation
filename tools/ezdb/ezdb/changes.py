import re
from dataclasses import dataclass
from .paths import get_changelog_path, get_code_version_path # MAVERICK EDIT

REGEX_CHANGE = r"-+\s*Version (?P<major>[0-9]+)\.(?P<minor>[0-9]+), .+?\`\`\`sql\s*(?P<sql>.+?)\s*\`\`\`.*?-{5}"

@dataclass
class Change:
    major_version: int
    minor_version: int
    sql: str

def get_changes() -> list[Change]:
    with open(get_changelog_path(), "r") as file:
        changelog = file.read()
        changes = []

        for change_match in re.finditer(REGEX_CHANGE, changelog, re.MULTILINE | re.DOTALL):
            changes.append(Change(
                int(change_match.group("major")),
                int(change_match.group("minor")),
                change_match.group("sql")
            ))

        changes.sort(key = lambda change: (change.major_version, change.minor_version), reverse = True)

        return changes

def get_current_version():
    changes = get_changes()
    return (changes[0].major_version, changes[0].minor_version)

# MAVERICK EDIT BEGIN - the schema version the game checks against (DB_MAJOR_VERSION and DB_MINOR_VERSION)
def get_code_version():
    with open(get_code_version_path(), "r") as file:
        defines = file.read()
    major = re.search(r"#define DB_MAJOR_VERSION (\d+)", defines)
    minor = re.search(r"#define DB_MINOR_VERSION (\d+)", defines)
    return (int(major.group(1)), int(minor.group(1)))
# MAVERICK EDIT END

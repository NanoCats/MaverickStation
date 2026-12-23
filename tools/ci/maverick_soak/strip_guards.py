"""TEMPORARY - strips the MAVERICK EDIT guards that skip bad global.vars keys, to test whether BYOND still needs them."""
import pathlib, re
files = [
    "code/controllers/master.dm",
    "code/controllers/failsafe.dm",
    "code/controllers/subsystem/timer.dm",
    "code/controllers/admin.dm",
    "code/modules/admin/view_variables/reference_tracking.dm",
    "code/modules/unit_tests/find_reference_sanity.dm",
]
pattern = re.compile(r"[ \t]*// MAVERICK EDIT BEGIN - BYOND 516\.169\d can [^\n]*global\.vars[^\n]*\n[^\n]*\n[^\n]*continue\n[ \t]*// MAVERICK EDIT END\n")
total = 0
for name in files:
    path = pathlib.Path(name)
    text = path.read_text()
    new, count = pattern.subn("", text)
    path.write_text(new)
    print(f"{name}: removed {count} guard(s)")
    total += count
print(f"total removed: {total}")

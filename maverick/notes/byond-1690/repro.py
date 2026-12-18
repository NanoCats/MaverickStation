"""Generate a standalone DM project on stdout. No game code required."""
import argparse

parser = argparse.ArgumentParser()
parser.add_argument("fields", type=int, help="ordinary datum fields")
parser.add_argument("--globals", type=int, default=0, help="extra globals after the fields")
parser.add_argument("--reuse", action="store_true", help="reuse field names on distinct types")
parser.add_argument("--prefix", action="store_true", help="add three globals before the fields")
args = parser.parse_args()

if args.prefix:
    for i in range(1, 4):
        print(f"var/global/extra{i} = {i}")
print("var/global/before_pad = 11")
for i in range(args.fields):
    name = i % 1000 if args.reuse else i
    print(f"/datum/pad{i // 1000}/var/x{name} = 1")
for i in range(args.globals):
    print(f"var/global/m{i} = {i}")
print("""var/global/after_pad = 22
/world/New()
    world.log << "direct [before_pad] [after_pad] length [length(global.vars)]"
    var/i = 0
    for(var/key in global.vars)
        i++
        if(i < 67)
            continue
        try
            var/value = global.vars[key]
            world.log << "slot [i] key '[key]' value [value]"
        catch(var/exception/e)
            world.log << "slot [i] null_key [isnull(key)] exception [e]"
    world.log << "end"
    shutdown()""")

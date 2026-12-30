#!/bin/bash
# Runs the AMAS soak round: an unattended stretch of a real map with AMAS staffing it and nobody playing.
# Usage: tools/maverick/amas_soak.sh [map] [minutes]
# Builds with -DAMAS_SOAK (which also needs -DUNIT_TESTS), runs the map, and leaves the report in data/amas_soak.txt.
# The soak test is the only one that runs in that build. See code/modules/unit_tests/~maverick/amas_soak.dm.
set -euo pipefail
MAP=${1:-deltastation}
MINUTES=${2:-20}
# Clear the last report, so a run that never starts cannot pass off the old one as its own
rm -f data/amas_soak.txt data/amas_soak.json data/amas_soak_interactions.log
if [ ! -f "_maps/$MAP.json" ]; then
	echo "No map called $MAP. Use the name of a file in _maps/ without .json, like deltastation." >&2
	exit 1
fi
bash tools/build/build.sh dm -DCBT -DUNIT_TESTS -DAMAS_SOAK -DAMAS_SOAK_MINUTES=$MINUTES
# Run the map the way tools/ci/run_server.sh does, with one difference: the live server's config
# (config/skyrat/skyrat_config.txt) turns off the decay subsystem's mob nests, and the CI config does not.
# Without this, Delta soaks filled maintenance with nest spiders that a real round never has.
tools/deploy.sh ci_test
mkdir -p ci_test/config ci_test/data
cp tools/ci/ci_config.txt ci_test/config/config.txt
echo "SSDECAY_DISABLE_NESTS" >> ci_test/config/config.txt
cp "_maps/$MAP.json" ci_test/data/next_map.json
(cd ci_test && DreamDaemon tgstation.dmb -close -trusted -verbose -params "log-directory=ci") || true
if [ ! -f ci_test/data/amas_soak.txt ]; then
	echo "The soak round wrote no report. Check the server output above." >&2
	exit 1
fi
mkdir -p data
cp ci_test/data/amas_soak.txt data/amas_soak.txt
cp ci_test/data/amas_soak.json data/amas_soak.json 2>/dev/null || true
cp ci_test/data/logs/ci/amas_interactions.log data/amas_soak_interactions.log 2>/dev/null || true
cat data/amas_soak.txt

#!/bin/bash
# prove.sh CASE VARIANT: proves one variant with the Apple silicon port of Rattle (`build.sh --prove`).
# Needs RATTLE_SRC (the port's rattle/ folder) and `rattle` on PATH. Logs go to CASE/VARIANT/.
set -u
root=$(cd "$(dirname "$0")/.." && pwd)
: "${RATTLE_SRC:?set RATTLE_SRC to the rattle/ folder of a punnerud/rattle checkout}"
export RATTLE_PROVE_ARGS="${RATTLE_PROVE_ARGS:---threads 10}"
dir=$root/cases/$1/$2
cd "$dir" || exit 2
mkdir -p "$root/bin"
nice -n 10 "$RATTLE_SRC/tools/rattle-mac/build.sh" case.crates -o "$root/bin/$1-$2" --prove > build.log 2>&1
code=$?
cp -f "$root/bin/$1-$2.build/prove.log" prove.log 2> /dev/null
echo "$1/$2: exit $code"
exit $code

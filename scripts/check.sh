#!/bin/bash
# check.sh [CASE...]: proves every case on the Mac port. Each buggy variant must be refused at the goal
# named in CASE/expected-goal, and each fixed variant must prove. Writes CASE/compiler-output.txt.
set -u
root=$(cd "$(dirname "$0")/.." && pwd)
cases=("$@")
[ ${#cases[@]} -gt 0 ] || cases=($(cd "$root/cases" && ls))
failed=0
for c in "${cases[@]}"; do
  "$root/scripts/prove.sh" "$c" buggy > /dev/null; buggy=$?
  "$root/scripts/prove.sh" "$c" fixed > /dev/null; fixed=$?
  goal=$(cat "$root/cases/$c/expected-goal")
  python3 "$root/scripts/excerpt.py" "$root/cases/$c/buggy/prove.log" "$root/cases/$c/buggy" > "$root/cases/$c/compiler-output.txt"
  if [ $buggy -ne 5 ] || ! grep -q "goal $goal\b" "$root/cases/$c/compiler-output.txt"; then
    echo "FAIL $c: buggy exit $buggy, expected a refusal at goal $goal"; failed=1
  elif [ $fixed -ne 0 ]; then
    echo "FAIL $c: fixed exit $fixed"; failed=1
  else
    echo "ok   $c: buggy refused at $goal, fixed proved"
  fi
done
exit $failed

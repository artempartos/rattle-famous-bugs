"""excerpt.py LOG ROOT: prints the prover's error for a refused variant, with ROOT's paths made relative.

Keeps the error line, the source pointer, each goal and the counterexample the prover found,
and drops the facts it lists and the template it offers for answering a goal by hand.
"""
import sys

log, root = sys.argv[1], sys.argv[2].rstrip("/") + "/"
lines = open(log, encoding="utf-8").read().splitlines()
out, keep, pointer = [], False, 0
for line in lines:
    line = line.replace(root, "")
    if line.startswith("error:"):
        keep = True
    if not keep:
        continue
    stripped = line.strip()
    if stripped.startswith("if a goal is false") or stripped.startswith("give those in proofs"):
        keep = False
        continue
    if stripped.startswith("-->"):
        pointer = 3
    elif pointer:
        pointer -= 1
        out.append(line)
        continue
    if (line.startswith("error:") or stripped.startswith("-->")
            or stripped.startswith("goal ") or stripped.startswith("given ")
            or stripped.startswith("-- The hypotheses hold") or stripped.startswith("-- at ")
            or stripped.startswith("-- change the statement") or stripped.startswith("-- a `usize`")):
        out.append(line)
print("\n".join(out))

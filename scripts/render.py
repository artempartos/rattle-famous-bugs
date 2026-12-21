"""render.py: puts each case's compiler-output.txt into its README, between the compiler-output markers."""
import pathlib
import re

root = pathlib.Path(__file__).resolve().parent.parent
for case in sorted((root / "cases").iterdir()):
    readme, output = case / "README.md", case / "compiler-output.txt"
    if not readme.exists() or not output.exists():
        continue
    block = "<!-- compiler-output -->\n```text\n" + output.read_text().rstrip() + "\n```\n<!-- /compiler-output -->"
    text = re.sub(r"<!-- compiler-output -->.*?<!-- /compiler-output -->", lambda _: block, readme.read_text(), flags=re.S)
    readme.write_text(text)
    print("rendered", case.name)

"""Build the CurseForge upload zip on the Desktop from the committed files.

    python tools/package.py

Writes ~/Desktop/Gripbar-<version>.zip with a single Gripbar/ folder inside,
the same files the release workflow packs: every tracked file except what
.pkgmeta ignores (tools, docs, .github, dotfiles). Commit first: files that
are not tracked are not packed, and the version comes from Gripbar.toc.
"""
import os
import re
import subprocess
import zipfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
os.chdir(ROOT)

IGNORED = ("tools/", "docs/", ".github/", ".gitignore", ".gitattributes", ".pkgmeta", "CLAUDE.md")

version = re.search(r"^## Version:\s*(\S+)", open("Gripbar.toc", encoding="utf-8").read(), re.M).group(1)
files = [f for f in subprocess.check_output(["git", "ls-files"], text=True).splitlines() if f and not f.startswith(IGNORED)]
dirty = subprocess.check_output(["git", "status", "--porcelain"], text=True).strip()
if dirty:
    print("note: uncommitted changes are packed as they are on disk:\n" + dirty)

out = os.path.join(os.path.expanduser("~"), "Desktop", "Gripbar-%s.zip" % version)
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as archive:
    for path in files:
        archive.write(path, "Gripbar/" + path)

with zipfile.ZipFile(out) as archive:
    bad = archive.testzip()
    print("%s: %d files, version %s%s" % (out, len(archive.namelist()), version, "" if bad is None else ", BROKEN " + bad))

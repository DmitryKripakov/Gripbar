"""Static checks for Gripbar, outside the game.

    pip install luaparser
    python tools/check.py

1. Every .lua file parses.
2. Every secure snippet (a Lua string in [[ ]] passed to SetAttribute, or kept
   in a local such as RECLAIM / PRECLICK) parses, and makes no table: the
   restricted environment refuses table constructors ("Direct table creation
   is not permitted") and the error shows only when the snippet runs.
3. Every literal passed to L("...") has a ruRU translation in Locale.lua, with
   the same format specifiers in the same order.

Exit code 1 when something fails.
"""
import glob
import os
import re
import sys

try:
    from luaparser import ast
except ImportError:
    sys.exit("luaparser is missing: pip install luaparser")

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
os.chdir(ROOT)

failures = 0


def fail(message):
    global failures
    failures += 1
    print("FAIL", message)


def lua_unescape(text):
    return text.replace('\\"', '"').replace("\\n", "\n").replace("\\\\", "\\")


sources = {path: open(path, encoding="utf-8").read() for path in sorted(glob.glob("*.lua"))}

# 1. Files parse.
for path, text in sources.items():
    try:
        ast.parse(text)
    except Exception as error:  # luaparser raises several kinds
        fail("%s does not parse: %s" % (path, str(error)[:300]))

# 2. Secure snippets.
SNIPPET = re.compile(r'(?:local (\w+) = |SetAttribute\("([\w-]+)", )\[\[(.*?)\]\]', re.S)
snippets = 0
for path, text in sources.items():
    for match in SNIPPET.finditer(text):
        snippets += 1
        name = "%s:%s" % (path, match.group(1) or match.group(2))
        body = match.group(3)
        try:
            ast.parse("local self, control, down, button, message = ...\n" + body)
        except Exception as error:
            fail("snippet %s does not parse: %s" % (name, str(error)[:300]))
        code = re.sub(r"--[^\n]*", "", re.sub(r'"(?:[^"\\]|\\.)*"', '""', body))
        if "{" in code:
            fail("snippet %s makes a table ({): not allowed in restricted code" % name)

# 3. Translations.
locale = sources.get("Locale.lua", "")
ru_block = locale[locale.find('if locale == "ruRU"'):]
translations = {}
for match in re.finditer(r'\["((?:[^"\\]|\\.)*)"\]\s*=\s*"((?:[^"\\]|\\.)*)"', ru_block):
    translations[lua_unescape(match.group(1))] = lua_unescape(match.group(2))

SPEC = re.compile(r"%[-+ #0]*\d*(?:\.\d+)?[sdfxXq%]")
used = set()
for path, text in sources.items():
    if path == "Locale.lua":
        continue
    for match in re.finditer(r'\bL\(\s*"((?:[^"\\]|\\.)*)"\s*\)', text):
        key = lua_unescape(match.group(1))
        used.add(key)
        if key not in translations:
            fail('%s: L("%s") has no ruRU translation' % (path, key[:90]))
for key, value in translations.items():
    if SPEC.findall(key) != SPEC.findall(value):
        fail('format specifiers differ: "%s" -> "%s"' % (key[:80], value[:80]))

unused = sorted(k for k in translations if k not in used)
print("%d files, %d secure snippets, %d L() literals, %d translations (%d only used indirectly, through tables of names)"
      % (len(sources), snippets, len(used), len(translations), len(unused)))
if failures:
    print("%d problem(s)" % failures)
    sys.exit(1)
print("all checks passed")

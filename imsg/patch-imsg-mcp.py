#!/usr/bin/env python3
"""My changes to imsg-mcp 1.25.7 (npm). Safe to run more than once.

1. Contacts: it matched phone numbers on Z22_OWNER, which holds a record *type*,
   not a person. One contact per address book got everyone else's numbers.
2. Unnamed groups: two members with the same first name showed up as one.
3. Colors come from ~/.config/theme/current.json, and change while it is open.
"""
import pathlib, sys

dist = pathlib.Path.home() / ".local/share/imsg-mcp/node_modules/imsg-mcp/dist"
db, tui = dist / "imessage-db-BSko5Wde.js", dist / "tui.js"


def edit(path, pairs):
    text = path.read_text()
    for old, new, count in pairs:
        if new in text and old not in text:
            continue
        if text.count(old) != count:
            sys.exit(f"{path.name}: expected {count} of {old[:50]!r}, found {text.count(old)}")
        text = text.replace(old, new)
    path.write_text(text)


edit(db, [
    ("WHERE ZOWNER = ? OR Z22_OWNER = ?", "WHERE ZOWNER = ?", 2),
    (".all(localId, localId)", ".all(localId)", 2),
    ("  return formatGroupName(participants.map((h) => groupMemberLabel(h, resolve(h))));",
     """  const full = [...new Set(participants.map((h) => resolve(h)))];
  const first = full.map((n) => groupMemberLabel(participants.includes(n) ? n : "", n));
  const count = (l) => first.filter((x) => x.toLowerCase() === l.toLowerCase()).length;
  return formatGroupName(first.map((l, i) => count(l) > 1 ? full[i] : l));""", 1),
])

text = tui.read_text()
start = text.find("// Local change:")
if start != -1:  # drop an earlier version of the color block
    text = text[:start] + text[text.index("function makeTheme("):]
colors = '''// Local change: colors from ~/.config/theme/current.json instead of ones derived from the accent.
function themeColors() {
  let c;
  try {
    c = JSON.parse(readFileSync(join(homedir(), ".config", "theme", "current.json"), "utf8")).colors;
  } catch {
    return {};
  }
  const mix = (a, b, t) => "#" + [1, 3, 5].map((i) => Math.round(parseInt(a.slice(i, i + 2), 16) * t + parseInt(b.slice(i, i + 2), 16) * (1 - t)).toString(16).padStart(2, "0")).join("");
  return {
    sent: { bg: c.mauve, fg: c.base, border: c.lavender },
    received: { bg: c.surface0, fg: c.text, border: c.surface1 },
    pending: { bg: c.surface1, fg: c.subtext0, border: c.surface2 },
    sentText: c.mauve,
    receivedText: c.text,
    senderName: c.teal,
    replyContext: c.overlay2,
    attachment: c.peach,
    lineNum: c.overlay0,
    groupBg: { sent: mix(c.mauve, c.base, 0.1), received: mix(c.surface0, c.base, 0.35) },
    selectionBg: c.surface1,
    sidebar: { selected: c.surface0, selectedFg: c.blue, unread: c.text, read: c.subtext1, snippet: c.overlay1, slug: c.blue, slugBg: c.mantle, separator: c.surface0, time: c.overlay1 },
    border: c.surface1,
    dot: c.mauve,
    header: { focused: { bg: c.surface0, fg: c.mauve }, dim: { bg: c.mantle, fg: c.overlay1 } },
    info: { label: c.overlay2, value: c.text },
    timestamp: c.overlay1,
    status: { bg: c.mantle, fg: c.subtext0, accent: c.mauve },
    help: { key: c.blue, desc: c.overlay1 },
    sms: c.green,
    edited: c.yellow,
    compose: { bg: c.surface0, fg: c.text, placeholder: c.overlay1 },
    dateSep: c.overlay0,
    drawer: { bg: c.mantle, border: c.surface1, label: c.overlay2, value: c.text },
    rustEngine: c.peach,
    cpuHigh: c.red
  };
}
'''
text = text.replace("function makeTheme(", colors + "function makeTheme(", 1)
text = text.replace("    ...MOCHA,\n", "")
for old in ("existsSync, copyFileSync, mkdirSync", "existsSync, copyFileSync, mkdirSync, readFileSync"):
    text = text.replace('import { %s } from "node:fs";' % old,
                        'import { existsSync, copyFileSync, mkdirSync, readFileSync, watchFile, unwatchFile } from "node:fs";')
if "readFileSync" not in text.split("import \"node:perf_hooks\"")[0]:
    sys.exit("tui.js: could not add readFileSync to its imports")
if "...themeColors()" not in text:
    old = "    ...derivePalette(accent),\n    glyphs:"
    assert text.count(old) == 1
    text = text.replace(old, "    ...derivePalette(accent),\n    ...themeColors(),\n    glyphs:")
# recolor while it's open
old = """function ThemeProvider({ value, children }) {
  return /* @__PURE__ */ jsx(ThemeCtx.Provider, { value, children });
}"""
new = """function ThemeProvider({ value: startValue, children }) {
  const [value, setValue] = useState(startValue);
  useEffect(() => {
    const file = join(homedir(), ".config", "theme", "current.json");
    const changed = () => setValue((old) => ({ ...old, ...themeColors() }));
    watchFile(file, { interval: 1000, persistent: false }, changed);
    return () => unwatchFile(file, changed);
  }, []);
  return /* @__PURE__ */ jsx(ThemeCtx.Provider, { value, children });
}"""
if new not in text:
    assert text.count(old) == 1, "ThemeProvider changed"
    text = text.replace(old, new)
tui.write_text(text)
print("imsg-mcp patched")

import collections
import re
from pathlib import Path

ROOT = Path(r"C:\Users\yzd20\Desktop\Project\ipdw")

print("== files ==")
for p in sorted(ROOT.rglob("*")):
    if p.is_file() and ".git" not in p.parts:
        print(f"  {p.relative_to(ROOT)!s:<56}{p.stat().st_size}")

pbx = (ROOT / "ipdw.xcodeproj" / "project.pbxproj").read_text(encoding="utf-8")
print("\n== pbxproj ==")
print("braces", pbx.count("{"), pbx.count("}"), "parens", pbx.count("("), pbx.count(")"))
ids = re.findall(r"\bAA[0-9A-F]{22}\b", pbx)
counter = collections.Counter(ids)
print("ids: unique", len(counter), "total refs", len(ids))
print("referenced only once:", [k for k, v in counter.items() if v == 1])
print("rootObject present:", 'rootObject = AA0000000000000000000001' in pbx)
print("sync group in target:", 'fileSystemSynchronizedGroups' in pbx)

print("\n== swift syntax smoke ==")
for p in sorted((ROOT / "ipdw").rglob("*.swift")):
    src = p.read_text(encoding="utf-8")
    balance = {
        "{": src.count("{") - src.count("}"),
        "(": src.count("(") - src.count(")"),
        "[": src.count("[") - src.count("]"),
    }
    bad = {k: v for k, v in balance.items() if v != 0}
    flag = "  <== CHECK" if bad else ""
    print(f"  {p.relative_to(ROOT)!s:<52} lines={len(src.splitlines()):<4} {bad or 'balanced'}{flag}")

print("\n== symbol cross-check ==")
allsrc = "\n".join(p.read_text(encoding="utf-8") for p in (ROOT / "ipdw").rglob("*.swift"))
for name in [
    "hourTextPadded", "clockText", "CityCatalog.title", "cycleFace",
    "ScreenKeeper.keepAwake", "PowerMonitor", "SettingsStore", "ClockStage",
]:
    print(f"  {name:<26}{allsrc.count(name)}")

#!/usr/bin/env python3
"""GHStore 版本号维护：默认补丁号 +1，也可 --set X.Y.Z 指定版本。

同步更新：
- AppScope/app.json5 的 versionName / versionCode
- oh-package.json5、entry/oh-package.json5 的 version
- ProfilePage.ets 中显示的版本文案
- signing/profile.json（本地自签 profile）
"""
import argparse
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
APP = ROOT / "AppScope/app.json5"
PROFILE = ROOT / "signing/profile.json"
PACKAGE_FILES = [ROOT / "oh-package.json5", ROOT / "entry/oh-package.json5"]
PROFILE_PAGE = ROOT / "entry/src/main/ets/pages/ProfilePage.ets"


def current():
    text = APP.read_text(encoding="utf-8")
    m = re.search(r'"versionName"\s*:\s*"(\d+)\.(\d+)\.(\d+)"', text)
    if not m:
        raise SystemExit("cannot read versionName from AppScope/app.json5")
    return tuple(int(x) for x in m.groups())


def version_code(major, minor, patch):
    # 1.0.0 -> 1000000, 1.1.1 -> 1010101, 1.1.2 -> 1010201
    return major * 1000000 + minor * 10000 + patch * 100 + 1 if (major, minor, patch) != (1, 0, 0) else 1000000


def replace_first(path, pattern, value):
    text = path.read_text(encoding="utf-8")
    new, n = re.subn(pattern, value, text, count=1)
    if n == 0:
        raise SystemExit(f"pattern not found in {path}: {pattern}")
    path.write_text(new, encoding="utf-8")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--set", dest="target", help="set exact version, e.g. 1.1.1")
    args = parser.parse_args()
    old = current()
    if args.target:
        m = re.fullmatch(r"(\d+)\.(\d+)\.(\d+)", args.target)
        if not m:
            raise SystemExit("invalid version, use X.Y.Z")
        new = tuple(int(x) for x in m.groups())
    else:
        new = (old[0], old[1], old[2] + 1)
    code = version_code(*new)
    old_code = version_code(*old)

    replace_first(APP, r'("versionCode"\s*:\s*)\d+', rf"\g<1>{code}")
    replace_first(APP, r'("versionName"\s*:\s*")\d+\.\d+\.\d+(")', rf"\g<1>{'.'.join(map(str, new))}\g<2>")
    for p in PACKAGE_FILES:
        replace_first(p, r'("version"\s*:\s*")\d+\.\d+\.\d+(")', rf"\g<1>{'.'.join(map(str, new))}\g<2>")
    replace_first(PROFILE_PAGE, rf"版本 \d+\.\d+\.\d+ \(\d+\)", f"版本 {'.'.join(map(str, new))} ({code})")
    if PROFILE.exists():
        data = json.loads(PROFILE.read_text(encoding="utf-8"))
        data["version-name"] = ".".join(map(str, new))
        data["version-code"] = code
        PROFILE.write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")

    print(f"version: {'.'.join(map(str, old))} ({old_code}) -> {'.'.join(map(str, new))} ({code})")


if __name__ == "__main__":
    main()

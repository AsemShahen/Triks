#!/usr/bin/env python3
"""Build a native Debian package for Trix from the exported Linux binary.

The script only needs Python 3 and the output of `packaging/export.sh`; it
writes the `.deb` itself (an `ar` archive with control/data tarballs), so it
works even on systems without dpkg installed.

Usage:
    VERSION=1.0.0 python3 packaging/deb.py
"""

from __future__ import annotations

import gzip
import os
import shutil
import stat
import sys
import tarfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BINARY = ROOT / "build" / "Trix.x86_64"
ICON = ROOT / "assets" / "icon.svg"
ICON_PNG = ROOT / "assets" / "icon.png"
README = ROOT / "README.md"
README_AR = ROOT / "README.ar.md"
DIST = ROOT / "dist"

PKG = "trix"
ARCH = "amd64"
VERSION = os.environ.get("VERSION", "1.0.0").strip() or "1.0.0"

DESKTOP = """[Desktop Entry]
Type=Application
Name=Trix
Name[ar]=تريكس
Comment=Trix card game (offline)
Comment[ar]=لعبة تريكس أوفلاين
Exec=/usr/games/trix
Icon=trix
Terminal=false
Categories=Game;CardGame;
Keywords=trix;cards;تريكس;
"""

CONTROL = """Package: {pkg}
Version: {version}
Section: games
Priority: optional
Architecture: {arch}
Maintainer: Asem Shahen <AsemShahen@users.noreply.github.com>
Installed-Size: {size}
Depends: libc6 (>= 2.34), libstdc++6, libx11-6, libxcursor1, libxinerama1, libxrandr2, libxi6, libgl1, libasound2t64 | libasound2, libpulse0, libfontconfig1, libfreetype6, libdbus-1-3, libudev1, libxkbcommon0
Recommends: fonts-dejavu-core
Description: تريكس — لعبة ورق عربية أوفلاين
 لعبة تريكس الكاملة لأربعة لاعبين وخمس طلبات،
 تعمل بدون إنترنت مع واجهة عربية كاملة.
"""

POSTINST = """#!/bin/sh
set -e
if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database -q /usr/share/applications || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -f -t /usr/share/icons/hicolor || true
fi
exit 0
"""

POSTRM = """#!/bin/sh
set -e
if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database -q /usr/share/applications || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -f -t /usr/share/icons/hicolor || true
fi
exit 0
"""

COPYRIGHT = """Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: Trix
Source: https://github.com/AsemShahen/Triks

Files: *
Copyright: 2026 Asem Shahen
License: MIT
 Permission is hereby granted, free of charge, to any person obtaining a copy
 of this software and associated documentation files (the "Software"), to deal
 in the Software without restriction, including without limitation the rights
 to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 copies of the Software, and to permit persons to whom the Software is
 furnished to do so, subject to the following conditions:
 .
 The above copyright notice and this permission notice shall be included in all
 copies or substantial portions of the Software.
 .
 THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
 SOFTWARE.
"""


def fail(message: str) -> None:
    print(f"خطأ: {message}", file=sys.stderr)
    raise SystemExit(1)


def set_mode(path: Path, mode: int) -> None:
    path.chmod(mode)


def tar_add(tar: tarfile.TarFile, src: Path, arcname: str) -> None:
    info = tar.gettarinfo(str(src), arcname)
    info.uid = info.gid = 0
    info.uname = info.gname = "root"
    info.mtime = int(time.time())
    if src.is_dir():
        info.mode = 0o755
        tar.addfile(info)
    else:
        info.mode = 0o755 if os.access(src, os.X_OK) else 0o644
        with src.open("rb") as handle:
            tar.addfile(info, handle)


def make_tar_gz(path: Path, root: Path, entries: list[str]) -> None:
    with tarfile.open(path, "w:gz", format=tarfile.GNU_FORMAT) as tar:
        for entry in entries:
            tar_add(tar, root / entry, f"./{entry}")


def ar_member(name: str, data: bytes) -> bytes:
    header = (
        f"{name:<16}"
        f"{int(time.time()):<12}"
        f"{0:<6}"
        f"{0:<6}"
        f"{'100644':<8}"
        f"{len(data):<10}"
        "`\n"
    ).encode("ascii")
    member = header + data
    if len(data) % 2:
        member += b"\n"
    return member


def main() -> None:
    if not BINARY.is_file():
        fail("لم أجد build/Trix.x86_64 — شغّل packaging/export.sh أولاً.")
    if not ICON.is_file():
        fail("لم أجد assets/icon.svg.")

    DIST.mkdir(exist_ok=True)
    tree = DIST / f"deb-{PKG}"
    if tree.exists():
        shutil.rmtree(tree)

    (tree / "DEBIAN").mkdir(parents=True)
    bin_dir = tree / "usr" / "games"
    app_dir = tree / "usr" / "share" / "applications"
    icon_dir = tree / "usr" / "share" / "icons" / "hicolor" / "scalable" / "apps"
    icon_png_dir = tree / "usr" / "share" / "icons" / "hicolor" / "256x256" / "apps"
    doc_dir = tree / "usr" / "share" / "doc" / PKG
    for directory in (bin_dir, app_dir, icon_dir, icon_png_dir, doc_dir):
        directory.mkdir(parents=True, exist_ok=True)

    (bin_dir / "trix").write_bytes(BINARY.read_bytes())
    set_mode(bin_dir / "trix", 0o755)
    (app_dir / "trix.desktop").write_text(DESKTOP, encoding="utf-8")
    set_mode(app_dir / "trix.desktop", 0o644)
    (icon_dir / "trix.svg").write_bytes(ICON.read_bytes())
    set_mode(icon_dir / "trix.svg", 0o644)
    if ICON_PNG.is_file():
        (icon_png_dir / "trix.png").write_bytes(ICON_PNG.read_bytes())
        set_mode(icon_png_dir / "trix.png", 0o644)

    if README.is_file():
        (doc_dir / "README.md").write_bytes(README.read_bytes())
        set_mode(doc_dir / "README.md", 0o644)
    if README_AR.is_file():
        (doc_dir / "README.ar.md").write_bytes(README_AR.read_bytes())
        set_mode(doc_dir / "README.ar.md", 0o644)
    (doc_dir / "copyright").write_text(COPYRIGHT, encoding="utf-8")
    set_mode(doc_dir / "copyright", 0o644)

    installed_bytes = sum(
        path.stat().st_size for path in tree.rglob("*") if path.is_file()
    )
    control = CONTROL.format(
        pkg=PKG,
        version=VERSION,
        arch=ARCH,
        size=max(1, installed_bytes // 1024),
    )
    (tree / "DEBIAN" / "control").write_text(control, encoding="utf-8")
    (tree / "DEBIAN" / "postinst").write_text(POSTINST, encoding="utf-8")
    (tree / "DEBIAN" / "postrm").write_text(POSTRM, encoding="utf-8")
    set_mode(tree / "DEBIAN" / "control", 0o644)
    set_mode(tree / "DEBIAN" / "postinst", 0o755)
    set_mode(tree / "DEBIAN" / "postrm", 0o755)

    control_tar = DIST / "control.tar.gz"
    data_tar = DIST / "data.tar.gz"
    make_tar_gz(
        control_tar,
        tree / "DEBIAN",
        ["control", "postinst", "postrm"],
    )

    data_entries = [
        str(path.relative_to(tree))
        for path in sorted(tree.rglob("*"))
        if path.parts[-1] != "DEBIAN" and "DEBIAN" not in path.parts
    ]
    make_tar_gz(data_tar, tree, data_entries)

    output = DIST / f"{PKG}_{VERSION}_{ARCH}.deb"
    with output.open("wb") as handle:
        handle.write(b"!<arch>\n")
        handle.write(ar_member("debian-binary", b"2.0\n"))
        handle.write(ar_member("control.tar.gz", control_tar.read_bytes()))
        handle.write(ar_member("data.tar.gz", data_tar.read_bytes()))
    set_mode(output, 0o644)

    control_tar.unlink()
    data_tar.unlink()
    shutil.rmtree(tree)

    print(f"✓ تم إنشاء الحزمة: {output}")
    print(f"  الحجم: {output.stat().st_size / (1024 * 1024):.1f} MB")
    print(f"  التثبيت: sudo apt install ./{output.name}")


if __name__ == "__main__":
    main()

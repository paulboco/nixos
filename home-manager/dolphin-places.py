#!/usr/bin/env python3
"""Hide entries in the Places panel of Dolphin (and of every other KDE file dialog).

Usage: dolphin-places.py PLACE [PLACE ...]

Each PLACE is one of:
    ~/Documents    a folder under the home directory
    /srv/data      an absolute folder
    trash:/        any other URL, matched as written

The Places entries live in ~/.local/share/user-places.xbel. KDE has no way to delete
a default entry, only to hide it, which is an <IsHidden>true</IsHidden> element in the
entry's KDE metadata. This script sets that flag and leaves everything else in the
file alone, so Dolphin can keep adding devices, bookmarks and so on.

Safe to run again and again: the file is only rewritten when something changes.
Run it with `python3 -I` so nothing in the current directory is imported.
"""

import os
import sys
import tempfile
import urllib.parse
import xml.etree.ElementTree as ET

XBEL = os.path.expanduser("~/.local/share/user-places.xbel")
KDE_OWNER = "http://www.kde.org"

# Keep the prefixes KDE writes, otherwise ElementTree renames them to ns0, ns1, ...
for prefix, uri in {
    "bookmark": "http://www.freedesktop.org/standards/desktop-bookmarks",
    "kdepriv": "http://www.kde.org/kdepriv",
    "mime": "http://www.freedesktop.org/standards/shared-mime-info",
}.items():
    ET.register_namespace(prefix, uri)


def key_for_place(place):
    """Turn a PLACE argument into the form used to compare with an href."""
    if place.startswith("~/") or place.startswith("/"):
        return os.path.normpath(os.path.expanduser(place))
    return place


def key_for_href(href):
    """Turn a bookmark href into the same form as key_for_place."""
    if href.startswith("file://"):
        return os.path.normpath(urllib.parse.unquote(href[len("file://"):]))
    return href


def child(parent, tag, attrs=None):
    """Return the first child with this tag (and attributes), creating it if missing."""
    for el in parent.findall(tag):
        if all(el.get(k) == v for k, v in (attrs or {}).items()):
            return el
    return ET.SubElement(parent, tag, attrs or {})


def main(places):
    if not places:
        sys.exit("usage: dolphin-places.py PLACE [PLACE ...]")

    if not os.path.exists(XBEL):
        # Dolphin creates the file the first time it runs.
        print(f"dolphin-places: {XBEL} does not exist yet. "
              "Start Dolphin once, then run the rebuild again.")
        return

    tree = ET.parse(XBEL)
    root = tree.getroot()
    wanted = {key_for_place(p): p for p in places}
    changed = False

    for bookmark in root.findall("bookmark"):
        key = key_for_href(bookmark.get("href", ""))
        if key not in wanted:
            continue
        wanted.pop(key)

        info = child(bookmark, "info")
        meta = child(info, "metadata", {"owner": KDE_OWNER})
        hidden = child(meta, "IsHidden")
        if (hidden.text or "").strip() != "true":
            hidden.text = "true"
            changed = True
            print(f"dolphin-places: hid {bookmark.findtext('title', key)}")

    for place in wanted.values():
        print(f"dolphin-places: {place} is not in the Places panel, skipped")

    if not changed:
        return

    # Qt's own writer puts a DOCTYPE line first and indents with one space.
    ET.indent(tree, space=" ")
    body = ET.tostring(root, encoding="unicode")
    data = '<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE xbel>\n' + body + "\n"

    # Write to a temporary file next to the original, then swap it in,
    # so Dolphin never sees a half-written file.
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(XBEL), prefix=".user-places.")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(data)
        os.replace(tmp, XBEL)
    except BaseException:
        os.unlink(tmp)
        raise


if __name__ == "__main__":
    main(sys.argv[1:])

#!/usr/bin/env python3
"""Hide entries and whole sections in the Places panel of Dolphin (and of every other KDE file dialog).

Usage: dolphin-places.py ITEM [ITEM ...]

Each ITEM is one of:
    ~/Documents    a folder under the home directory
    /srv/data      an absolute folder
    trash:/        any other URL, matched as written
    group:Remote   a whole section, by its internal name (see GROUPS below)

The Places entries live in ~/.local/share/user-places.xbel. KDE has no way to delete
a default entry or section, only to hide it:
    - an entry is hidden by an <IsHidden>true</IsHidden> element in its own KDE metadata
    - a section is hidden by a <GroupState-NAME-IsHidden>true</GroupState-NAME-IsHidden>
      element in the KDE metadata of the file's top-level <info>
This script sets those flags and leaves everything else in the file alone, so Dolphin can
keep adding devices, bookmarks and so on.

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
GROUP_PREFIX = "group:"

# Section names as KDE stores them (see stateNameForGroupType in KFilePlacesModel).
# On screen: Places, Remote, Recent, Search For, Devices, Removable Devices, Tags.
GROUPS = {"Places", "Remote", "RecentlySaved", "SearchFor", "Devices", "RemovableDevices", "Tags"}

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


def main(items):
    if not items:
        sys.exit("usage: dolphin-places.py ITEM [ITEM ...]")

    groups = [i[len(GROUP_PREFIX):] for i in items if i.startswith(GROUP_PREFIX)]
    places = [i for i in items if not i.startswith(GROUP_PREFIX)]
    for name in groups:
        if name not in GROUPS:
            sys.exit(f"dolphin-places: unknown section '{name}', use one of: {', '.join(sorted(GROUPS))}")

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

    # The section flags sit in the top-level <info>, next to kde_places_version.
    root_meta = child(child(root, "info"), "metadata", {"owner": KDE_OWNER})
    for name in groups:
        flag = child(root_meta, f"GroupState-{name}-IsHidden")
        if (flag.text or "").strip() != "true":
            flag.text = "true"
            changed = True
            print(f"dolphin-places: hid the {name} section")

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

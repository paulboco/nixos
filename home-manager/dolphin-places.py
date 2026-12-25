#!/usr/bin/env python3
"""Hide entries and whole sections in the Places panel of Dolphin (and of every other KDE file dialog).

Usage: dolphin-places.py [--add JSON] ITEM [ITEM ...]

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

--add JSON adds entries, each placed directly under an existing entry. JSON is a list of objects:
    {"path": "~/nixos", "after": "~/Downloads", "title": "nixos", "icon": "folder"}
An entry that is already in the file is left alone. If "after" is not found,
the new entry goes to the end of the list.

Safe to run again and again: the file is only rewritten when something changes.
Run it with `python3 -I` so nothing in the current directory is imported.
"""

import json
import os
import random
import sys
import time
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


def add_place(root, spec):
    """Insert a bookmark for spec["path"] directly after the one for spec["after"].

    Returns True if the file changed.
    """
    key = key_for_place(spec["path"])
    bookmarks = root.findall("bookmark")
    if any(key_for_href(b.get("href", "")) == key for b in bookmarks):
        return False

    title = spec.get("title") or os.path.basename(key)
    new = ET.Element("bookmark", {"href": "file://" + urllib.parse.quote(key)})
    ET.SubElement(new, "title").text = title
    info = ET.SubElement(new, "info")
    ET.SubElement(
        ET.SubElement(info, "metadata", {"owner": "http://freedesktop.org"}),
        "{http://www.freedesktop.org/standards/desktop-bookmarks}icon",
        {"name": spec.get("icon", "folder")},
    )
    # KDE ids look like "<unix time>/<counter>"; they only need to be unique.
    ET.SubElement(
        ET.SubElement(info, "metadata", {"owner": KDE_OWNER}), "ID"
    ).text = f"{int(time.time())}/{random.randrange(10**7)}"

    anchor = key_for_place(spec["after"]) if spec.get("after") else None
    after = next((b for b in bookmarks if key_for_href(b.get("href", "")) == anchor), None)
    if after is None:
        root.append(new)
        print(f"dolphin-places: added {title} at the end ({spec.get('after')} not found)")
    else:
        root.insert(list(root).index(after) + 1, new)
        print(f"dolphin-places: added {title} after {after.findtext('title', spec['after'])}")
    return True


def main(argv):
    additions = []
    if argv[:1] == ["--add"]:
        if len(argv) < 2:
            sys.exit("dolphin-places: --add needs a JSON argument")
        additions = json.loads(argv[1])
        argv = argv[2:]
    items = argv
    if not items and not additions:
        sys.exit("usage: dolphin-places.py [--add JSON] ITEM [ITEM ...]")

    groups = [i[len(GROUP_PREFIX):] for i in items if i.startswith(GROUP_PREFIX)]
    places = [i for i in items if not i.startswith(GROUP_PREFIX)]
    for name in groups:
        if name not in GROUPS:
            sys.exit(f"dolphin-places: unknown section '{name}', use one of: {', '.join(sorted(GROUPS))}")

    if not os.path.exists(XBEL):
        # Dolphin creates the file the first time it runs.
        print(f"dolphin-places: {XBEL} does not exist yet. "
              "Start Dolphin once, then restart the Home Manager service.")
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

    for spec in additions:
        changed |= add_place(root, spec)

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

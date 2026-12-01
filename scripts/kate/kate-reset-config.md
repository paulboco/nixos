# Kate: Reset Configuration

With Kate closed, run this:

```bash
~/nixos/scripts/kate/kate-reset-config.sh
```

Going by your earlier `find` results, you should see about 11 `deleted:` lines,  
now with your real `/home/paulboco/...` paths:

- `~/.config/kate`
- `~/.config/kate-externaltoolspluginrc`
- `~/.config/katerc`
- `~/.config/katevirc`
- `~/.local/state/katestaterc`
- `~/.local/state/UserFeedback.org.kde.kate`
- `~/.local/share/kate`
- the four Trash entries:
    - `Trash/files/katerc`
    - `Trash/files/katevirc.org`
    - `Trash/info/katerc.trashinfo`
    - `Trash/info/katevirc.org.trashinfo`

It ends with `Kate reset complete.`

- **No lines for `kxmlgui6/kate` or `~/.cache/kate`.**  
    Your search didn't find them, so the script skips them silently.
- **The count may differ.**  
    If you've opened Kate since that search, new files may exist,  
    and the output will list whatever is there now.
- **If Kate is open,** it prints `Kate is running.  Quit it first.`  
    and deletes nothing.

Then Kate will start with its defaults, and the first launch recreates a few files.  
A later `nixos-rebuild switch` also re-applies the four settings from `kate.nix`.

To confirm the reset worked, run `find` again.  
Your repo contains `scripts/kate/`, so I'm excluding it this time.  
The `~/nixos` exclusion in my earlier command didn't work because the  
quoted `~` wasn't expanded, so use this one:

```bash
find ~ -iname '*kate*' -not -path "$HOME/nixos/*" -not -path '*/.git/*' 2>/dev/null
```

Right after the reset it should print nothing.

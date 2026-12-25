# kde-reset

`../kde-reset.sh` resets Kate, Dolphin and Konsole to their defaults, then runs
`sudo nixos-rebuild switch` and restarts `home-manager-<user>.service`, so Nix re-applies the
settings it declares. A rebuild alone does not restart the service when nothing changed.

It permanently deletes each app's config, state, cache and sessions. The Trash is left alone.  
Nothing is backed up.

## Usage

1. Quit Kate, Dolphin and Konsole.
2. Switch to a TTY with Ctrl+Alt+F3.  
    The script refuses to run from a graphical terminal.
3. Log in and run:

```bash
~/nixos/scripts/kde/kde-reset.sh
```

4. When it finishes, press Ctrl+Alt+F2 (or Ctrl+Alt+F1) to return to the graphical session.

## Scripts

`kde-reset.sh` calls these in order and stops at the first failure, so a failed reset never
leads to a rebuild:

- `kate-reset-config.sh`
- `dolphin-reset-config.sh`
- `konsole-reset-config.sh`

Each one can also be run on its own.  
Quit the app first.

# NixOS Initial Setup Guide

## Post-install

1. **Check the release** (this config needs NixOS 26.11):

    ```bash
    nixos-version
    ```

    It must print `26.11`. If it prints `26.05`, the installer image was too old. Install again from a 26.11 image. The script below checks this too and stops if the release is wrong.

2. **Run the setup script** (recommended). Download it, then run it from your home folder:

    ```bash
    curl -fsSLO https://raw.githubusercontent.com/paulboco/nixos/main/_doc/nixos-initial-setup/nixos-initial-setup.sh
    ```

    ```bash
    bash nixos-initial-setup.sh
    ```

    It checks that the installed NixOS release is the one this config is written for, and stops if it is not. Then it sets your global git name and email, clones `main` to `~/nixos`, and checks that the config's `system.stateVersion` matches the installed release. Then it copies this machine's `hardware-configuration.nix`, replaces `/etc/nixos` with a symlink to `~/nixos`, and offers to run the first rebuild.

3. **Reboot** when the rebuild finishes. A dialog titled **Reboot to finish the setup** opens at the end of the rebuild. Click **Reboot now**. Click **Later** and reboot yourself if you prefer.

## By hand (what the script does)

1. **Get git** (not installed by default on a fresh minimal system):

    ```bash
    nix-shell -p git
    ```

2. **Set your git name and email:**

    ```bash
    git config --global user.email 601397+paulboco@users.noreply.github.com
    ```

    ```bash
    git config --global user.name paulboco
    ```

3. **Clone over HTTPS** (no SSH keys exist yet):

    ```bash
    git clone https://github.com/paulboco/nixos ~/nixos
    ```

4. **Move into the repo:**

    ```bash
    cd ~/nixos
    ```

5. **Check the config's release:**

    ```bash
    grep 'system.stateVersion' configuration.nix
    ```

    It must show `26.11`, the same as `nixos-version`. If not, install again from the matching image.

6. **Copy the hardware config of this machine.** `hardware-configuration.nix` is ignored by git, so the clone has none, and a fresh install has new filesystem UUIDs anyway:

    ```bash
    cp /etc/nixos/hardware-configuration.nix hardware-configuration.nix
    ```

7. **Move the generated config aside and symlink yours:**

    ```bash
    sudo mv /etc/nixos /etc/nixos.bak
    ```

    ```bash
    sudo ln -s ~/nixos /etc/nixos
    ```

8. **Rebuild:**

    ```bash
    sudo nixos-rebuild switch
    ```

9. **Reboot** when the rebuild finishes. A dialog titled **Reboot to finish the setup** opens at the end of the rebuild. Click **Reboot now**.

The hardware config is never committed, so there is nothing to commit after the rebuild.

## First login after the reboot

The setup checklist waits for the reboot. The rebuild runs inside your live session, so the dialog service starts at the end of the rebuild. It only asks for a reboot then. It records the boot it ran in, and the checklist shows at the first login in a different boot. Logging out and in without rebooting shows the reboot dialog again.

### Panel widgets

- The Volume Scroll Area and Toolbox widgets appear in the bottom panel, just left of the system tray, within a few seconds of the desktop loading.
- Nothing is restarted and there is no wait. The panel briefly redraws the tray, clock and Minimize All widgets, which are re-added after the two new widgets.
- If the widgets do not appear, log out and in. Plasma may not have known the new widgets when the rebuild ran inside a live session.
- Normal logins change nothing.

### Setup dialog

A dialog titled **Finish setting up this computer** opens a few seconds after each login (after the reboot) until both Sublime license files exist. Work through it in order:

1. **Log in to your accounts.** Firefox: Bitwarden, Gmail. Chromium: Bitwarden, GitHub, Claude. Do this first: the GitHub login below happens in Chromium, and Bitwarden fills it in.
2. **Quit Sublime Text** if it is open.
3. **Click Log in and clone.** A terminal opens and:
    - Logs in to GitHub with `gh`. It prints a one-time code and copies it to the clipboard. Press Enter, paste the code at `github.com/login/device` in Chromium, and click Authorize. This step is skipped if `gh` is already logged in.
    - Restores the Sublime Text settings from the private repo `nixos-sublime-text-config`. If `~/.config/sublime-text` is already a clone it is updated in place. Otherwise it is moved aside to a timestamped `.bak-` folder first, so nothing is deleted.
    - Clones the private repo `browser-mojo` (the Chrome extension) to `~/.extensions/browser-mojo`.

    Press Enter when it says Done. The dialog comes back so the remaining steps stay on screen.
4. **Enter your Sublime Text and Sublime Merge licenses** by hand, in each app.
5. **Quit every Chromium window, then start Chromium again** so it loads the `browser-mojo` extension. That includes the Claude app window, which is Chromium too. All Chromium windows share one process, and the flags come from whichever window opened first, so one window left open keeps the old flags. Both launchers (the panel's Chromium and the Claude app) use the same flagged Chromium. Chromium is started with `--load-extension` pointing at `~/.extensions/browser-mojo` once that folder exists (added by the wrapper in `modules/chromium-mojo.nix`), so nothing is loaded by hand. Before the clone Chromium gets no flag and shows no error. The extension shows under `chrome://extensions` as an unpacked extension. If Chromium is ever replaced by Google Chrome, the flag stops working and you load the folder by hand there: turn on Developer mode, choose Load unpacked, and pick the folder.

Optional, for MarkdownPreview: quit Sublime Text, run `sublime-text-online`, run Package Control: Satisfy Libraries, then quit and start Sublime Text normally.

Click **Close** to dismiss the dialog. It returns at the next login until both licenses exist. To open it without logging out, run these two commands, one at a time. The first makes the service treat this boot as a new one:

```bash
echo reset > ~/.local/state/first-login-reminder/boot-id
```

```bash
systemctl --user start first-login-reminder.service
```

## Notes

- **Username:** Create your user as `paulboco` during install. The config and Home Manager both expect that name.
- **Password:** The config sets none. Run `passwd paulboco` if the installer didn't set one.
- **`stateVersion`:** Leave both `"26.11"` values alone. If the installed NixOS release differs from 26.11, check that Home Manager's `release-26.11` still matches your nixpkgs.
- **Home Manager conflicts:** `backupFileExtension = "backup"` renames existing dotfiles (e.g. KDE configs from a Calamares install) to `*.backup` instead of failing the rebuild.
- **Fetch failure:** If the rebuild fails on `fetchTarball`, it's a network problem. Fix the connection and rerun.
- **Shared drive (optional, off by default):** `modules/shared-drive.nix` is commented out in `configuration.nix`. If you turn it on:
    - It hardcodes `uid=1000`, so `paulboco` must be the first normal user (check with `id`).
    - It mounts `1DE0-DB30` at `/mnt/shared` (check the UUID with `lsblk -f`).
    - It is `nofail`, so a missing drive won't block boot, but it won't mount if the UUID changed.

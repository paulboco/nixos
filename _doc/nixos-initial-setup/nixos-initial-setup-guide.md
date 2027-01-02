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

    It checks that the installed NixOS release is the one this config is written for, and stops if it is not. Then it sets your global git name and email, and clones `main` to `~/nixos`. Then it copies this machine's `hardware-configuration.nix`, replaces `/etc/nixos` with a symlink to `~/nixos`, and offers to run the first rebuild.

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

5. **Copy the hardware config of this machine.** `hardware-configuration.nix` is ignored by git, so the clone has none, and a fresh install has new filesystem UUIDs anyway:

    ```bash
    cp /etc/nixos/hardware-configuration.nix hardware-configuration.nix
    ```

6. **Move the generated config aside and symlink yours:**

    ```bash
    sudo mv /etc/nixos /etc/nixos.bak
    ```

    ```bash
    sudo ln -s ~/nixos /etc/nixos
    ```

7. **Rebuild:**

    ```bash
    sudo nixos-rebuild switch
    ```

8. **Reboot** when the rebuild finishes. A dialog titled **Reboot to finish the setup** opens at the end of the rebuild. Click **Reboot now**.

The hardware config is never committed, so there is nothing to commit after the rebuild.

## First login after the reboot

The setup wizard waits for the reboot. The rebuild runs inside your live session, so the dialog service starts at the end of the rebuild. It only asks for a reboot then. It records the boot it ran in, and the wizard shows at the first login in a different boot. Logging out and in without rebooting shows the reboot dialog again.

### Panel widgets

- The Volume Scroll Area, Activities button and Toolbox widgets appear in the bottom panel, just left of the system tray, within a few seconds of the desktop loading.
- Nothing is restarted and there is no wait. The panel briefly redraws the tray, clock and Minimize All widgets, which are re-added after those three.
- If the widgets do not appear, log out and in. Plasma may not have known the new widgets when the rebuild ran inside a live session.
- Normal logins change nothing.

### Setup wizard

A wizard titled **PaulboCo Setup** opens a few seconds after each login (after the reboot) until all nine steps are done. Each step is checked on the machine, and **Next** turns on once it is done. Move through it with **Back** and **Next**:

1. **Firefox setup.** Customize the toolbar: pin and reorder extensions, add the Home and Developer buttons, and remove the Show sidebar button. Then log in to Bitwarden and Gmail. Tick each box when done. **Next** turns on once all are ticked.
2. **Chromium setup.** Customize the toolbar: pin and reorder extensions, and add the Developer tools button. Then log in to Bitwarden, GitHub, Claude and NordVPN. Do this before the next page: the GitHub login there happens in Chromium, and Bitwarden fills it in. Tick each box when done. **Next** turns on once all are ticked.
3. **Log in to GitHub.** Click **Log in to GitHub**. A terminal opens and `gh` prints a one-time code, which is also copied to the clipboard. Press Enter, paste the code at `github.com/login/device` in Chromium, and click Authorize. Press Enter when the terminal says Done. **Next** turns on once you are logged in.
4. **Clone repos.** Close Sublime Text if it is open, then click **Clone repos**. A terminal opens and:
    - Restores the Sublime Text settings from the private repo `nixos-sublime-text-config`. If `~/.config/sublime-text` is already a clone it is updated in place. Otherwise it is moved aside to a timestamped `.bak-` folder first, so nothing is deleted.
    - Clones the private repo `browser-mojo` (the Chrome extension) to `~/.extensions/browser-mojo`.
    - Clones the private repo `nixos-settings` to `~/nixos-settings`.

    Press Enter when it says Done. **Next** turns on once all three clones exist.
5. **Set up Dark Reader.** In Firefox and again in Chromium, open Dark Reader, then **More** > **All settings**:
    1. **Advanced** > **Import Settings**, and pick `~/nixos-settings/dark-reader/Dark-Reader-Settings.json`.
    2. **Activation**: enter your email and license code, then click **Activate**. The code is in neither repo.

    Tick the boxes as you go. **Next** turns on once all four are ticked. To keep later changes to the site list, export over that file, then commit and push in `~/nixos-settings`.
6. **Set up Sublime Suite.** Click **Install licenses**. A terminal opens and decrypts both licenses from `secrets/`. When it asks for the age key, paste the `AGE-SECRET-KEY` line from Bitwarden. The key is not saved to disk, and the clipboard history is cleared afterward. **Next** turns on once both license files exist.

    Then update the Sublime Text libraries:
    1. Open Sublime Text (Online).
    2. Wait for it to update libraries. If it doesn't, run Package Control: Satisfy Libraries.
    3. Close Sublime Text (Online).

7. **Set up Browser Mojo.** In Chromium, open `chrome://extensions`, turn on Developer mode, click Load unpacked, and pick `~/.extensions/browser-mojo`. **Next** turns on once the extension is installed. Chromium keeps it in your profile, so this is done once. If Chromium is ever replaced by Google Chrome, the same steps apply, but this page only checks Chromium.

    Then open the puzzle-piece menu, pin your preferred extensions and reorder them as desired. The wizard does not check the pins.

8. **Set the desktop wallpapers.** Click **Install wallpapers**. A terminal opens and sets `daily-wallpaper` on Daily and `coding-wallpaper` on Code. Press Enter when it says Done. **Next** turns on once both pictures are set.

9. **Printer and scanner.** Click **Install printer and scanner**. A terminal opens and rebuilds with the Lexmark drivers from `~/nixos-settings/lexmark/`. Enter your login password, and press Enter when it says Done. If you do not need them on this install, click **Skip on this install**. Until this step is run, a rebuild warns that the printer and scanner were left out.

After step 9 comes the **Finished** page. Click **Reboot to finish**, which restarts the computer.

The **Status** panel at the bottom of pages 3, 4, 6, 7, 8 and 9 shows what is done. The buttons on pages 3, 4, 6, 8 and 9 are greyed out once their items are found.

**Close** is off while a setup terminal is open.

The wizard opens on the first step that is not done. Click **Close** to dismiss it. It returns at the next login until all nine steps are done. To open it without logging out, run these two commands, one at a time. The first makes the service treat this boot as a new one. Once every step is done the wizard does not open. To read its pages then, run `bash ~/nixos/scripts/wizard-preview.sh`.

```bash
echo reset > ~/.local/state/paulboco-setup-wizard/boot-id
```

```bash
systemctl --user restart paulboco-setup-wizard.service
```

## Notes

- **Username:** Create your user as `paulboco` during install. The config and Home Manager both expect that name.
- **Password:** The config sets none. Run `passwd paulboco` if the installer didn't set one.
- **`stateVersion`:** Leave both `"26.11"` values alone, also after an upgrade. They do not name the running release. When the config moves to a new release, change `wanted_release` in the setup script, the assertion in `configuration.nix` and Home Manager's `release-26.11` URL.
- **Home Manager conflicts:** `backupFileExtension = "backup"` renames existing dotfiles (e.g. KDE configs from a Calamares install) to `*.backup` instead of failing the rebuild.
- **Fetch failure:** If the rebuild fails on `fetchTarball`, it's a network problem. Fix the connection and rerun.
- **Data drives:** `modules/shared-drive.nix` and `modules/backup-drive.nix` are on by default. Don't format these partitions during a reinstall.
    - The exFAT partition labeled `exFAT` mounts at `/mnt/exFAT`, and the ext4 partition labeled `ext4` mounts at `/mnt/ext4`. Check the labels with `lsblk -f`.
    - The shared drive hardcodes `uid=1000`, so `paulboco` must be the first normal user (check with `id`).
    - Both are `nofail`, so a missing drive won't block boot.
    - The ext4 drive holds the backups (`backups/.bup`) and the Plasma Vault (`vaults/pbc-vault.enc`). The vault unlocks with its existing passphrase.

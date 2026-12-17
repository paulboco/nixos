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

    It asks for the NixOS release of the installer image you used, and will not continue unless that matches the installed system. Then it clones `main` to `~/nixos` and checks that the config is written for the same release. Then it copies this machine's `hardware-configuration.nix`, replaces `/etc/nixos` with a symlink to `~/nixos`, and offers to run the first rebuild.

3. **Reboot** to confirm the new generation boots.

## By hand (what the script does)

1. **Get git** (not installed by default on a fresh minimal system):

    ```bash
    nix-shell -p git
    ```

2. **Clone over HTTPS** (no SSH keys exist yet):

    ```bash
    git clone https://github.com/paulboco/nixos ~/nixos
    ```

3. **Move into the repo:**

    ```bash
    cd ~/nixos
    ```

4. **Check the config's release:**

    ```bash
    grep 'system.stateVersion' configuration.nix
    ```

    It must show `26.11`, the same as `nixos-version`. If not, install again from the matching image.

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

8. **Reboot** to confirm the new generation boots.

The hardware config is never committed, so there is nothing to commit after the rebuild.

## First login after the first rebuild

- The Volume Scroll Area and Toolbox widgets appear in the bottom panel, just left of the system tray, within a few seconds of the desktop loading.
- Nothing is restarted and there is no wait. The panel briefly redraws the tray, clock and Minimize All widgets, which are re-added after the two new widgets.
- If the widgets do not appear, log out and in. Plasma may not have known the new widgets when the rebuild ran inside a live session.
- Normal logins change nothing.


- **Username:** Create your user as `paulboco` during install. The config and Home Manager both expect that name.
- **Password:** The config sets none. Run `passwd paulboco` if the installer didn't set one.
- **`stateVersion`:** Leave both `"26.11"` values alone. If the installed NixOS release differs from 26.11, check that Home Manager's `release-26.11` still matches your nixpkgs.
- **Home Manager conflicts:** `backupFileExtension = "backup"` renames existing dotfiles (e.g. KDE configs from a Calamares install) to `*.backup` instead of failing the rebuild.
- **Fetch failure:** If the rebuild fails on `fetchTarball`, it's a network problem. Fix the connection and rerun.
- **Shared drive (optional, off by default):** `modules/shared-drive.nix` is commented out in `configuration.nix`. If you turn it on:
    - It hardcodes `uid=1000`, so `paulboco` must be the first normal user (check with `id`).
    - It mounts `1DE0-DB30` at `/mnt/shared` (check the UUID with `lsblk -f`).
    - It is `nofail`, so a missing drive won't block boot, but it won't mount if the UUID changed.

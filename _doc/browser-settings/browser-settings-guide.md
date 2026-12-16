# Browser Settings Guide

Two layers keep Firefox and Chromium set up the way you want:

- **The NixOS module** (`modules/browsers.nix`) sets the locked settings and the extensions. It works on a fresh install with no backup.
- **The profile archives** bring back everything personal: bookmarks, open tabs, logins, extension data and all other settings.

## What the module sets

These are policies. Both browsers show them as managed, and they cannot be changed in the browser. To change one, edit `modules/browsers.nix` and rebuild.

| Setting | Firefox | Chromium |
|---|---|---|
| Extensions | Bitwarden, uBlock Origin | Bitwarden, uBlock Origin Lite |
| Toolbar | Bitwarden placed on the toolbar when first installed (you can still move it) | Both extensions pinned (cannot be unpinned) |
| Password manager | off | off |
| Address and card autofill | off | off |
| Downloads | ask where to save each file, and ask before handling new file types | ask where to save each file |
| Startup | restore the previous session | continue where you left off |
| AI features | off (chatbot, link previews, smart tab groups, translations, PDF alt text) | not set |
| New tab page | no Top Stories, sponsored content, logo or widgets | managed notice and extension name hidden in the footer |
| Notifications and location | new requests blocked | not set |
| Website appearance | dark | not set |
| Telemetry and studies | off | not set |
| Tab groups | no drag-to-group | not set |

Everything else (theme, search engine, bookmarks, other extensions) stays under your control.

Chromium no longer runs the full uBlock Origin, so the module installs uBlock Origin Lite (ID `ddkjiahejlhfcafbddmgiahcphecmpfh`).

## Check the policies

1. **Firefox:** open `about:policies`. The status must be **Active** and list `ExtensionSettings`, `PasswordManagerEnabled`, `PromptForDownloadLocation`, `DisableTelemetry`, `Permissions` and `Preferences`. The **Errors** tab must be empty.
2. **Chromium:** open `chrome://policy`. It must list `PasswordManagerEnabled`, `PromptForDownloadLocation`, `RestoreOnStartup`, `NTPFooterManagementNoticeEnabled`, `NTPFooterExtensionAttributionEnabled` and `ExtensionSettings`, with no errors.

## Restore the profiles from the archives

| Archive | Restores to |
|---|---|
| `firefox-config-mozilla.tar.gz` | `~/.config/mozilla` |
| `chromium-config.tar.gz` | `~/.config/chromium` |

Only for the nixpkgs Firefox and Chromium. Do not restore into Flatpak folders in `~/.var/app`.

Before wiping the machine, have your Bitwarden master password and your two-factor method (or a recovery code) away from it, and keep the archives on another drive.

1. **Go to the folder that holds the archives** and check them:

    ```bash
    cd ~/Desktop/browser-settings-backup && ls -l firefox-config-mozilla.tar.gz chromium-config.tar.gz
    ```

2. **Close everything.** Quit Firefox, Chromium and the Claude app window (it uses the Chromium profile). Then check:

    ```bash
    pgrep -a -f 'firefox|chromium'
    ```

    It must print nothing. Do not start a browser again until step 5. Starting one creates a new empty profile.

3. **Move any fresh profile aside:**

    ```bash
    [ -e ~/.config/mozilla ] && mv ~/.config/mozilla ~/.config/mozilla.fresh; [ -e ~/.config/chromium ] && mv ~/.config/chromium ~/.config/chromium.fresh; ls -d ~/.config/mozilla* ~/.config/chromium* 2>&1
    ```

    No folder named exactly `mozilla` or `chromium` should be listed.

4. **Extract and check:**

    ```bash
    tar -xzf firefox-config-mozilla.tar.gz -C ~/.config && tar -xzf chromium-config.tar.gz -C ~/.config && cat ~/.config/mozilla/firefox/profiles.ini && ls ~/.config/mozilla/firefox
    ```

    The `Path=` line in `profiles.ini` must name a folder in the `ls` listing.

5. **Start the browsers.** Firefox: `about:addons` lists Bitwarden and uBlock Origin. Chromium: `chrome://extensions` lists Bitwarden and uBlock. Both should reopen your last tabs.

    If a browser opened with a blank profile, quit it, run the `pgrep` check from step 2, and repeat steps 3 and 4.

6. **Clean up** after a few days of normal use, once nothing is missing. Keep the archives.

    ```bash
    rm -rf ~/.config/mozilla.fresh ~/.config/chromium.fresh
    ```

## Notes

- **Bitwarden:** the extension comes back with the profile, but you may have to log in again with your master password. Biometric and "unlock with device" settings do not carry over. The vault re-syncs on login.
- **Signed-in sites,** including claude.ai, ask you to sign in again.
- **The Claude app window** (`home-manager/claude-web-app.nix`) is a Chromium window, so it shares the Chromium profile.
- **Firefox studies:** `nimbus.rollouts.enabled` cannot be set through policy. The module uses `DisableFirefoxStudies`, the closest policy. Check the studies toggle in Settings > Privacy after a rebuild.
- **Dark appearance** is declared as a typed number in the `Preferences` policy, because Firefox reads a bare `0` as false.
- **`DisableAppUpdate`** shows as `true` in `about:policies`. NixOS sets it, because updates come through Nix.
- **`programs.chromium`** also writes policy files for Brave and Google Chrome. They have no effect unless you install those browsers.

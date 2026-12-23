{ lib, pkgs }:

# Shared helpers for the KDE modules in this directory. Wired in once through
# _module.args.kde in ../home-manager.nix, so each module just takes `kde` as an argument.
#
# All write helpers return a shell snippet (one `run kwriteconfig6 ...` line per key),
# meant to be spliced into a home.activation script.
#
# Values:
#   bool          -> true / false
#   int           -> the number
#   string        -> shell-escaped, so spaces and quotes are safe
#   kde.raw "..." -> spliced into the script as is, for $HOME and similar
#   float         -> not allowed (Nix prints 1.7 as 1.700000), write it as a string "1.7"
let
    kw = "${pkgs.kdePackages.kconfig}/bin/kwriteconfig6";

    formatValue = val:
        if builtins.isAttrs val && val ? kdeRaw then val.kdeRaw
        else if builtins.isBool val then (if val then "true" else "false")
        else if builtins.isFloat val then
            throw "kde-helpers: write float values as strings, e.g. \"1.7\""
        else lib.escapeShellArg (toString val);

    # fileArg is already a shell word. prefix is a list of outer groups (may be empty).
    # attrs is { <group> = { <key> = <value>; ... }; ... }, the group is appended to prefix.
    mkLines = fileArg: prefix: attrs:
        lib.concatStringsSep "\n" (
            lib.flatten (
                lib.mapAttrsToList (group: keys:
                    lib.mapAttrsToList (key: val:
                        let
                            groups = lib.concatMapStringsSep " " (g: "--group ${lib.escapeShellArg g}") (prefix ++ [ group ]);
                            value = formatValue val;
                            # A value starting with "-" would be read as an option, so end option parsing first.
                            sep = lib.optionalString (lib.hasPrefix "-" value) "-- ";
                        in
                        "run \"${kw}\" --file ${fileArg} ${groups} --key ${lib.escapeShellArg key} ${sep}${value}"
                    ) keys
                ) attrs
            )
        );

    # Only set when the socket exists. At boot nobody is logged in yet, and an address that points
    # nowhere stops Home Manager's dconfSettings step, which then starts no temporary bus.
    dbusEnv = ''
        if [ -S "/run/user/$(id -u)/bus" ]; then
            export DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$(id -u)/bus"
        fi
    '';
in
{
    kwriteconfig = kw;
    kreadconfig = "${pkgs.kdePackages.kconfig}/bin/kreadconfig6";

    # Mark a string to be spliced into the script unescaped (for $HOME and similar).
    raw = s: { kdeRaw = s; };

    # Write to ~/.config/<fileName>
    writeConfig = fileName: attrs:
        mkLines (lib.escapeShellArg fileName) [ ] attrs;

    # Same, with outer groups in front: [AC][Display] is prefix [ "AC" ] and attrs { Display = { ... }; }
    writeConfigAt = fileName: prefix: attrs:
        mkLines (lib.escapeShellArg fileName) prefix attrs;

    # Write to a custom path. The path is double quoted, so $HOME expands.
    writePathConfig = filePath: attrs:
        mkLines "\"${filePath}\"" [ ] attrs;

    # Needed in activation scripts, where the session bus address is not set under sudo.
    inherit dbusEnv;

    # Ask the running plasmashell to evaluate a Plasma script over its scripting D-Bus API.
    # Needs a running Plasma session, otherwise the step is skipped and does nothing.
    runPlasmaScript = jsCode: ''
        ${dbusEnv}
        run ${pkgs.kdePackages.qttools}/bin/qdbus org.kde.plasmashell /PlasmaShell \
            org.kde.PlasmaShell.evaluateScript ${lib.escapeShellArg jsCode} || true
    '';
}

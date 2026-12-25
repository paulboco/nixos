{ lib, kde, ... }:

let
    name = "pbc-vault";

    # Both folders are on the ext4 drive (modules/backup-drive.nix)
    vaults = "/mnt/ext4/vaults";

    # The encrypted folder doubles as the vault's id in plasmavaultrc
    encrypted = "${vaults}/${name}.enc";
in
{
    # The Plasma Vault entry shown in the system tray.
    # The package (kdePackages.plasma-vault) is in modules/user-packages.nix.
    #
    # Declared here: the name, locations, backend and networking option.
    # Not declared: the encrypted files and gocryptfs.conf (restore them from the backup),
    # the passphrase (never put it in this repo), and Plasma's last status and error.
    #
    # The keys are reapplied on every activation, so changes made in the vault's settings
    # are reset at the next reboot, or at
    # the next rebuild that changes the Home Manager config. To change them, edit this file.
    home.activation.plasmaVault = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        ${kde.writeConfig "plasmavaultrc" {
            EncryptedDevices = {
                "${encrypted}" = true;
            };

            "${encrypted}" = {
                inherit name;
                backend = "gocryptfs";
                mountPoint = "${vaults}/${name}";

                # true turns off networking while the vault is open
                offlineOnly = true;
            };
        }}
    '';
}

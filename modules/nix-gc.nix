{ ... }:

# Once a week, deletes system generations older than 30 days and then every
# Nix store file that nothing uses any more. The current generation is always kept.
# A deleted generation can no longer be rolled back to.
# The boot menu shows at most 10 generations (modules/boot.nix).
# Import from configuration.nix: imports = [ ./modules/nix-gc.nix ];

{
    nix.gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 30d";
    };
}

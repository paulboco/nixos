{ ... }:

{
    # Firefox and Chromium policies. They are locked: the browser UI shows them as managed.
    # Firefox policies go to /etc/firefox/policies/policies.json, Chromium policies to
    # /etc/chromium/policies/managed/. Check them at about:policies and chrome://policy.
    #
    # Firefox itself is installed by programs.firefox.enable in configuration.nix
    # and Chromium by modules/user-packages.nix, so neither is installed here.

    programs.firefox = {
        # Restore the previous session's windows and tabs (3 = "open previous windows and tabs")
        preferences = {
            "browser.startup.page" = 3;
        };

        policies = {
            # Password managers off (Bitwarden is the only one)
            PasswordManagerEnabled = false;
            OfferToSaveLogins = false;
            AutofillAddressEnabled = false;
            AutofillCreditCardEnabled = false;

            # Ask where to save each download
            PromptForDownloadLocation = true;

            # Extensions
            ExtensionSettings = {
                "{446900e4-71c2-419f-a6a7-df9c091e268b}" = {
                    # Bitwarden
                    installation_mode = "force_installed";
                    install_url = "https://addons.mozilla.org/firefox/downloads/latest/bitwarden-password-manager/latest.xpi";
                };
                "uBlock0@raymondhill.net" = {
                    # uBlock Origin
                    installation_mode = "force_installed";
                    install_url = "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi";
                };
            };
        };
    };

    programs.chromium = {
        enable = true;

        extensions = [
            "nngceckbapebfimnlniiiahkandclblb" # Bitwarden
            # uBlock Origin Lite. Chromium no longer runs the full uBlock Origin.
            # Confirm the ID of your installed copy at chrome://extensions (Details).
            "ddkjiahejlhfcafbddmgiahcphecmpfh"
        ];

        extraOpts = {
            # Password managers off
            PasswordManagerEnabled = false;
            AutofillAddressEnabled = false;
            AutofillCreditCardEnabled = false;

            # Ask where to save each download
            PromptForDownloadLocation = true;

            # Continue where you left off
            RestoreOnStartup = 1;
        };
    };
}

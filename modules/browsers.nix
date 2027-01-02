{ ... }:

{
    # Firefox and Chromium policies. They are locked: the browser UI shows them as managed.
    # Firefox policies go to /etc/firefox/policies/policies.json, Chromium policies to
    # /etc/chromium/policies/managed/. Check them at about:policies and chrome://policy.
    #
    # Firefox itself is installed by programs.firefox.enable in configuration.nix
    # and Chromium by modules/user-packages.nix, so neither is installed here.

    programs.firefox = {
        preferences = {
            # Restore the previous session's windows and tabs (3 = "open previous windows and tabs")
            "browser.startup.page" = 3;

            # Ask whether to open or save new file types
            "browser.download.always_ask_before_handling_new_types" = true;

            # No drag-to-group for tabs
            "browser.tabs.dragDrop.createGroup.enabled" = false;

            # Ctrl+Tab cycles through tabs in recently used order
            "browser.ctrlTab.sortByRecentlyUsed" = true;

            # Show the full URL, including https://, in the address bar
            "browser.urlbar.trimURLs" = false;

            # Always show the bookmarks toolbar
            "browser.toolbars.bookmarks.visibility" = "always";

            # AI features off
            "browser.ai.control.default" = "blocked";
            "browser.ai.control.generatedWidgets" = "blocked";
            "browser.ai.control.linkPreviewKeyPoints" = "blocked";
            "browser.ai.control.pdfjsAltText" = "blocked";
            "browser.ai.control.sidebarChatbot" = "blocked";
            "browser.ai.control.smartTabGroups" = "blocked";
            "browser.ai.control.smartWindow" = "blocked";
            "browser.ai.control.speechRecognition" = "blocked";
            "browser.ai.control.translations" = "blocked";
            "browser.ml.chat.enabled" = false;
            "browser.ml.chat.page" = false;
            "browser.ml.linkPreview.enabled" = false;
            "browser.smartwindow.memories.generateFromConversation" = false;
            "browser.smartwindow.memories.generateFromHistory" = false;
            "browser.tabs.groups.smart.enabled" = false;
            "browser.tabs.groups.smart.userEnabled" = false;
            "browser.translations.enable" = false;
            "extensions.ml.enabled" = false;
            "pdfjs.enableAltText" = false;

            # New tab page: no Top Stories, sponsored content, logo or widgets
            "browser.newtabpage.activity-stream.feeds.section.topstories" = false;
            "browser.newtabpage.activity-stream.hideLogo" = true;
            "browser.newtabpage.activity-stream.showSponsored" = false;
            "browser.newtabpage.activity-stream.showSponsoredCheckboxes" = false;
            "browser.newtabpage.activity-stream.showSponsoredTopSites" = false;
            "browser.newtabpage.activity-stream.widgets.enabled" = false;
        };

        policies = {
            # Password managers off (Bitwarden is the only one)
            PasswordManagerEnabled = false;
            OfferToSaveLogins = false;
            AutofillAddressEnabled = false;
            AutofillCreditCardEnabled = false;

            # No saved form or search entries
            DisableFormHistory = true;

            # Ask where to save each download
            PromptForDownloadLocation = true;

            # Telemetry and studies off
            DisableTelemetry = true;
            DisableFirefoxStudies = true;

            # Block new notification and location requests
            Permissions = {
                Notifications = {
                    BlockNewRequests = true;
                    Locked = true;
                };
                Location = {
                    BlockNewRequests = true;
                    Locked = true;
                };
            };

            # Dark website appearance. The value is 0, so Type is needed:
            # without it Firefox reads 0 as false. programs.firefox.preferences cannot set a Type.
            Preferences = {
                # Spark theme. "default" leaves it changeable in Firefox.
                "extensions.activeThemeID" = {
                    Value = "nova-spark@mozilla.org";
                    Status = "default";
                    Type = "string";
                };
                "layout.css.prefers-color-scheme.content-override" = {
                    Value = 0;
                    Status = "locked";
                    Type = "number";
                };
            };

            # Extensions
            ExtensionSettings = {
                "{446900e4-71c2-419f-a6a7-df9c091e268b}" = {
                    # Bitwarden, placed on the toolbar when first installed
                    installation_mode = "force_installed";
                    install_url = "https://addons.mozilla.org/firefox/downloads/latest/bitwarden-password-manager/latest.xpi";
                    default_area = "navbar";
                };
                "uBlock0@raymondhill.net" = {
                    # uBlock Origin
                    installation_mode = "force_installed";
                    install_url = "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi";
                };
                "{1585f20b-4ee0-4f94-b48a-3719b091df78}" = {
                    # YouTube Shorts Normal Player
                    installation_mode = "force_installed";
                    install_url = "https://addons.mozilla.org/firefox/downloads/latest/youtube-shorts-normal-player/latest.xpi";
                };
                "addon@darkreader.org" = {
                    # Dark Reader, placed on the toolbar when first installed
                    installation_mode = "force_installed";
                    install_url = "https://addons.mozilla.org/firefox/downloads/latest/darkreader/latest.xpi";
                    default_area = "navbar";
                };
            };
        };
    };

    programs.chromium = {
        enable = true;

        # Extensions are installed through ExtensionSettings below and pinned by hand,
        # so programs.chromium.extensions is left unset to avoid two policies for one extension.
        extraOpts = {
            # Password managers off
            PasswordManagerEnabled = false;
            AutofillAddressEnabled = false;
            AutofillCreditCardEnabled = false;

            # Ask where to save each download
            PromptForDownloadLocation = true;

            # Continue where you left off
            RestoreOnStartup = 1;

            # Block notifications and location for every site (2 = block)
            DefaultNotificationsSetting = 2;
            DefaultGeolocationSetting = 2;

            # Sites cannot check whether you have payment methods saved
            PaymentMethodQueryEnabled = false;

            # AI form understanding off (2 = not allowed)
            AutofillPredictionSettings = 2;

            # Show the home button and always show the bookmarks bar
            ShowHomeButton = true;
            BookmarkBarEnabled = true;

            # Hide the "managed by your organization" notice in the New Tab page footer
            NTPFooterManagementNoticeEnabled = false;
            NTPFooterExtensionAttributionEnabled = false;

            ExtensionSettings = {
                "nngceckbapebfimnlniiiahkandclblb" = {
                    # Bitwarden
                    installation_mode = "force_installed";
                    update_url = "https://clients2.google.com/service/update2/crx";
                };
                # uBlock Origin Lite. Chromium no longer runs the full uBlock Origin.
                "ddkjiahejlhfcafbddmgiahcphecmpfh" = {
                    installation_mode = "force_installed";
                    update_url = "https://clients2.google.com/service/update2/crx";
                };
                # NordVPN. It is a proxy for Chromium's traffic only. Log in by hand.
                "fjoaledfpmneenckfbpdfhkmimnjocfa" = {
                    installation_mode = "force_installed";
                    update_url = "https://clients2.google.com/service/update2/crx";
                };
                # Dark Reader. Set it up by hand: "Enabled by Default" off, then list sites.
                "eimadpbcbfnmbkopoojfekhnkhdbieeh" = {
                    installation_mode = "force_installed";
                    update_url = "https://clients2.google.com/service/update2/crx";
                };
            };
        };

        # Defaults you can change in the browser
        extraOptsRecommended = {
            # Block third-party cookies
            BlockThirdPartyCookies = true;

            # Do not preload pages (2 = do not predict network actions)
            NetworkPredictionOptions = 2;
        };

        # First-run defaults for a new profile. You can change them in the browser.
        # They apply only when Chromium creates a profile; an existing profile ignores them.
        initialPrefs = {
            # Do not auto-pin new tab groups to the bookmarks bar
            auto_pin_new_tab_groups = false;

            # Do not show tab groups in the bookmarks bar
            bookmark_bar.show_tab_groups = false;

            # Hide the tab search button
            tab_search.pinned_to_tabstrip = false;

            # Page zoom 110% (zoom level is log base 1.2 of the zoom factor)
            partition.default_zoom_level.x = 0.5227586988632231;
        };
    };
}

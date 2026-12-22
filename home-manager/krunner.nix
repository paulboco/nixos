{ config, lib, kde, ... }:

let
    # One <plugin id>Enabled key per plugin in the [Plugins] group of krunnerrc.
    # The ids are the plugin file names under /run/current-system/sw/lib/qt-6/plugins/kf6/krunner,
    # plus the DBus runners listed in /run/current-system/sw/share/krunner/dbusplugins.
    setEnabled = value: ids: builtins.listToAttrs (map (id: { name = "${id}Enabled"; inherit value; }) ids);

    on = [
        "krunner_services"          # Applications: apps by name
        "baloosearch"               # File Search: files and folders by name and content
        "calculator"                # Calculator
        "unitconverter"             # Unit Converter
        "krunner_dictionary"        # Dictionary: asks the dict.org server, only for "define <word>"
        "krunner_spellcheck"        # Spell Checker: "spell <word>"
        "krunner_systemsettings"    # System Settings: opens settings pages by name
    ];

    off = [
        "krunner_webshortcuts"      # Web Search Keywords (gg:, wp: and similar)
        "browserhistory"            # Browser History
        "browsertabs"               # Browser Tabs
        "krunner_appstream"         # Software Center (Discover)
        "krunner_recentdocuments"   # Recent Documents
        "krunner_bookmarksrunner"   # Bookmarks
        "krunner_placesrunner"      # Places
        "locations"                 # Locations (typed paths and URLs)
        "krunner_shell"             # Command Line
        "windows"                   # Windows (KWin DBus runner)
        "krunner_kwin"              # KWin
        "krunner_sessions"          # Desktop Sessions (lock, log out, restart)
        "krunner_powerdevil"        # Power Management
        "org.kde.activities2"       # Activities
        "krunner_plasma-desktop"    # Plasma Desktop Shell
        "org.kde.datetime"          # Date and Time
        "krunner_charrunner"        # Character Picker
        "krunner_katesessions"      # Kate Sessions
        "krunner_konsoleprofiles"   # Konsole Profiles
        "helprunner"                # Help
        "krunner_colors"            # Colors
        "krunner_keys"              # Keys
        "krunner_kill"              # Terminate Applications
    ];
    # Baloo skips every file or folder whose name matches one of these patterns, for names and content.
    # This is Baloo's own default list (file patterns first, then folder names).
    defaultExcludeFilters = [
        "*~" "*.part" "*.o" "*.la" "*.lo" "*.loT" "*.moc" "moc_*.cpp" "qrc_*.cpp" "ui_*.h"
        "cmake_install.cmake" "CMakeCache.txt" "CTestTestfile.cmake" "libtool" "config.status"
        "confdefs.h" "autom4te" "conftest" "confstat" "Makefile.am" "*.gcode" ".ninja_deps"
        ".ninja_log" "build.ninja" "*.csproj" "*.m4" "*.rej" "*.gmo" "*.pc" "*.omf" "*.aux"
        "*.tmp" "*.po" "*.vm*" "*.nvram" "*.rcore" "*.swp" "*.swap" "lzo" "litmain.sh" "*.orig"
        ".histfile.*" ".xsession-errors*" "*.map" "*.so" "*.a" "*.db" "*.qrc" "*.ini" "*.init"
        "*.img" "*.vdi" "*.vbox*" "vbox.log" "*.qcow2" "*.vmdk" "*.vhd" "*.vhdx" "*.sql"
        "*.sql.gz" "*.ytdl" "*.tfstate*" "*.class" "*.pyc" "*.pyo" "*.elc" "*.qmlc" "*.jsc"
        "*.fastq" "*.fq" "*.gb" "*.fasta" "*.fna" "*.gbff" "*.faa"
        "po" "CVS" ".svn" ".git" "_darcs" ".bzr" ".hg" "CMakeFiles" "CMakeTmp" "CMakeTmpQmake"
        ".moc" ".obj" ".pch" ".uic" ".npm" ".yarn" ".yarn-cache" "__pycache__" "node_modules"
        "node_packages" "nbproject" ".terraform" ".venv" "venv" "core-dumps" "lost+found"
        ".snapshots"
    ];

    # Patterns taken off that list so the files can be found: PHP and server config (*.ini),
    # SQL scripts (*.sql) and gettext translations (*.po).
    # Add a pattern here to make files of that kind searchable.
    searchableFilters = [ "*.ini" "*.sql" "*.po" ];

    home = config.home.homeDirectory;

    # Hidden folders are indexed (that is where the dotfiles are), so the noisy ones are left out:
    # caches, the trash, Baloo's own index, the browser profile and Sublime Text's generated folders.
    # Paths are relative to the home folder.
    excludedHiddenFolders = [
        ".cache"
        ".local/share/Trash"
        ".local/share/baloo"
        ".config/chromium"
        ".config/sublime-text/Backup"
        ".config/sublime-text/Cache"
        ".config/sublime-text/Index"
        ".config/sublime-text/Lib"
        ".config/sublime-text/Log"

        # Plasma Vault: unlocked vaults and their encrypted files
        "Vaults"
        ".local/share/plasma-vault"
    ];
in
{
    # KRunner (Alt+Space, Alt+F2) and the search box in the application menu find only:
    #   - apps by name
    #   - files and folders by name, and the text inside files (through Baloo, the file indexer)
    #   - calculator and unit converter
    #   - word definitions, by typing "define <word>"
    #   - spelling checks, by typing "spell <word>"
    #   - System Settings pages by name
    # Every other KRunner plugin is off, including all web results.
    # Writes only the keys below, other settings in krunnerrc and baloofilerc keep working.
    # The keys are reapplied on every activation, so changes made in System Settings > Search
    # are reset at the next switch.
    home.activation.krunnerAndBalooSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        ${kde.writeConfig "krunnerrc" {
            Plugins = (setEnabled true on) // (setEnabled false off);
        }}

        ${kde.writeConfig "baloofilerc" {
            "Basic Settings" = {
                # Indexing on
                "Indexing-Enabled" = true;
            };

            General = {
                # Index file contents, not only names
                "only basic indexing" = false;

                # Home, and the exFAT partition shared with Windows (modules/shared-drive.nix).
                # The path is skipped while the partition is not mounted.
                folders = "${home}/,/mnt/shared/";

                # Index hidden folders (.config, .local and the other dotfile folders)
                "index hidden folders" = true;

                # ...except the noisy ones listed at the top of this file
                "exclude folders" = lib.concatMapStringsSep "," (p: "${home}/${p}/") excludedHiddenFolders;

                # Baloo skips source code files (.nix, .sh, .py, .json, .xml and more) by default.
                # An empty list indexes them too. Folders such as .git and node_modules
                # are still skipped by the default exclude filters.
                "exclude mimetypes" = "";

                # The exclude patterns, without the ones in searchableFilters.
                "exclude filters" = lib.concatStringsSep "," (lib.subtractLists searchableFilters defaultExcludeFilters);

                # Baloo adds its defaults back when this number is lower than its own version of the list,
                # which would undo the removals above. A high number keeps the list as written here.
                # The cost is that new default patterns in future KDE releases are not picked up.
                "exclude filters version" = 999;
            };
        }}
    '';
}

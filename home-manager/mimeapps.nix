{ lib, kde, ... }:

let
    # Point every type in the list at one app.
    openWith = app: types: lib.genAttrs types (_: app);
in
{
    # Default Applications is stored in ~/.config/mimeapps.list. xdg.mimeApps is not used
    # because it would replace the whole file with a read-only symlink, and System Settings
    # could no longer change any other default. This writes only the keys below, so a change
    # made in System Settings to one of them is reset the next time Home Manager activates.
    # .ts and .tsx files are identified as Qt translation and Tiled tileset files, so those
    # two types stand in for TypeScript. .jsx is identified as text/plain.
    # inode/directory is left out on purpose: mpc-qt and Gwenview also claim folders.
    home.activation.mimeappsSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        ${kde.writeConfig "mimeapps.list" {
            "Default Applications" =
                # Web
                openWith "chromium-browser.desktop" [
                    "text/html"
                    "application/xhtml+xml"
                    "x-scheme-handler/http"
                    "x-scheme-handler/https"
                ]
                # Text, Markdown, scripts and code. sublime_text.desktop is the offline entry
                # from modules/sublime.nix, which installs it.
                // openWith "sublime_text.desktop" [
                    "text/plain"
                    "text/markdown"
                    "text/x-shellscript"
                    "text/x-python"
                    "text/x-python3"
                    "text/x-nix"
                    "text/css"
                    "text/javascript"
                    "text/vnd.trolltech.linguist"
                    "application/x-tiled-tsx"
                ]
                # Video
                // openWith "io.github.mpc_qt.mpc-qt.desktop" [
                    "video/mp4"
                    "video/x-m4v"
                    "video/x-matroska"
                    "video/webm"
                    "video/vnd.avi"
                    "video/x-msvideo"
                    "video/quicktime"
                    "video/mpeg"
                    "video/mp2t"
                    "video/ogg"
                    "video/3gpp"
                    "video/x-ms-wmv"
                    "video/x-flv"
                ]
                # Audio
                // openWith "io.github.mpc_qt.mpc-qt.desktop" [
                    "audio/mpeg"
                    "audio/mp4"
                    "audio/aac"
                    "audio/flac"
                    "audio/ogg"
                    "audio/x-vorbis+ogg"
                    "audio/opus"
                    "audio/vnd.wave"
                    "audio/x-wav"
                    "audio/x-aiff"
                    "audio/x-ms-wma"
                ]
                # Images
                // openWith "org.kde.gwenview.desktop" [
                    "image/jpeg"
                    "image/png"
                    "image/gif"
                    "image/webp"
                    "image/bmp"
                    "image/tiff"
                    "image/avif"
                    "image/heif"
                    "image/jxl"
                    "image/svg+xml"
                ]
                # PDF. org.kde.okular.desktop does not list PDF, this entry does.
                // openWith "okularApplication_pdf.desktop" [
                    "application/pdf"
                ]
                # Archives
                // openWith "org.kde.ark.desktop" [
                    "application/zip"
                    "application/x-7z-compressed"
                    "application/vnd.rar"
                    "application/x-tar"
                    "application/gzip"
                    "application/x-compressed-tar"
                    "application/x-bzip-compressed-tar"
                    "application/x-bzip2-compressed-tar"
                    "application/x-xz-compressed-tar"
                    "application/x-zstd-compressed-tar"
                ];
        }}
    '';
}

"""PaulboCo setup wizard, started by paulboco-setup-wizard.nix.

Usage: paulboco-setup-wizard.py SETUP_COMMAND PAGES_DIR [--preview]

SETUP_COMMAND is run in Konsole with the argument "login" (the "Log in to GitHub"
button), "clone" (the "Clone repos" button), "licenses" (the "Install
licenses" button), "wallpapers" (the "Install wallpapers" button) or "printer" (the "Install printer and scanner" button).
PAGES_DIR holds the text of each page (*.html) and the shared style.css.
The HTML and CSS are limited to Qt's rich text subset. Two additions: a line
holding <checkbox>Label</checkbox> becomes a checkbox that can be clicked, and a
line holding <button></button> marks where a setup page's button goes (without
it, the button goes under the text).

Each step page has a `fulfilled` boolean, worked out from the machine each time
(only a Next click on pages 1, 2 and 5, and Skip on page 9, are saved). Next stays disabled until it is true. Once all nine steps are
fulfilled, the Finished page with "Reboot to finish" can be reached, and the
wizard no longer opens at login.

--preview is for editing the pages (see scripts/wizard-preview.sh): every page is
reachable, the setup buttons do nothing, "Reboot to finish" does not
reboot, and saved files are reloaded.
"""

import html
import json
import re
import sys
from pathlib import Path

from PySide6.QtCore import QProcess, Qt, QTimer
from PySide6.QtWidgets import (
    QApplication,
    QCheckBox,
    QLabel,
    QMessageBox,
    QPushButton,
    QVBoxLayout,
    QWidget,
    QWizard,
    QWizardPage,
)

CHECKBOX = re.compile(r"<checkbox>(.*?)</checkbox>", re.DOTALL)
BUTTON = "<button></button>"

# Status panel text
DONE_COLOR = "#3f6"
TODO_COLOR = "#fb4"

STATUS_HEADING = '<h4 style="margin: 0">Status</h4>'

# Plasma's own restart: it ends the session first, so open apps can close cleanly
REBOOT = [
    "busctl", "--user", "call", "org.kde.Shutdown", "/Shutdown",
    "org.kde.Shutdown", "logoutAndReboot",
]

HOME = Path.home()
PAGES = Path(sys.argv[2])
PREVIEW = "--preview" in sys.argv[3:]
CONFIG = HOME / ".config"

# (label, path that exists once the step is done)
# gh writes hosts.yml when it logs in. The token in it is not checked.
GITHUB = [("GitHub login", CONFIG / "gh/hosts.yml")]
CLONES = [
    ("Sublime Text settings", CONFIG / "sublime-text/.git"),
    ("browser-mojo", HOME / ".extensions/browser-mojo/.git"),
    ("nixos-settings", HOME / "nixos-settings/.git"),
]
LICENSES = [
    ("Sublime Text license", CONFIG / "sublime-text/Local/License.sublime_license"),
    ("Sublime Merge license", CONFIG / "sublime-merge/Local/License.sublime_license"),
]

# Chromium's record of each extension, keyed by ID, in one of these two files. It
# is saved with a short delay.
CHROMIUM_PREFS = [
    CONFIG / "chromium/Default/Preferences",
    CONFIG / "chromium/Default/Secure Preferences",
]
EXTENSION = HOME / ".extensions/browser-mojo"

# The pictures wallpaper.nix copies, and where Plasma records each desktop's choice
WALLPAPERS = [
    ("Daily wallpaper", "/.local/share/wallpapers/paulboco/daily-wallpaper.png"),
    ("Code wallpaper", "/.local/share/wallpapers/paulboco/coding-wallpaper.png"),
]
APPLETSRC = CONFIG / "plasma-org.kde.plasma.desktop-appletsrc"

# Written by modules/printer.nix and modules/scanner.nix once their driver is installed
DRIVERS = [
    ("Printer driver", Path("/etc/paulboco/lexmark-printer")),
    ("Scanner driver", Path("/etc/paulboco/lexmark-scanner")),
]

# Written when Next is clicked on pages 1, 2 and 5, the steps that cannot be checked
STATE = HOME / ".local/state/paulboco-setup-wizard"
FIREFOX_DONE = STATE / "firefox-done"
CHROMIUM_DONE = STATE / "chromium-done"
DARK_READER_DONE = STATE / "dark-reader-done"
PRINTER_SKIPPED = STATE / "printer-skipped"


def read_page(name):
    return (PAGES / name).read_text(encoding="utf-8")


def styled(body):
    return f"<style>{read_page('style.css')}</style>{body}"


def all_exist(items):
    return all(path.exists() for _, path in items)


def rich_label(body):
    label = QLabel(styled(body))
    label.setTextFormat(Qt.TextFormat.RichText)
    label.setWordWrap(True)
    return label


def page_widget(source):
    """Build a page's text, with a QCheckBox for each <checkbox> tag.

    Returns the widget and its checkboxes. widget.button_slot is the layout at
    the <button></button> tag, or None without one.
    """
    widget = QWidget()
    layout = QVBoxLayout(widget)
    layout.setContentsMargins(0, 0, 0, 0)
    layout.setSpacing(6)
    boxes = []
    widget.button_slot = None
    for number, section in enumerate(source.split(BUTTON)):
        if number:
            widget.button_slot = QVBoxLayout()
            # Set the next heading apart from the button
            widget.button_slot.setContentsMargins(0, 0, 0, 10)
            layout.addLayout(widget.button_slot)
        # split() alternates between HTML and checkbox labels
        for index, part in enumerate(CHECKBOX.split(section)):
            if index % 2:
                box = QCheckBox(html.unescape(part.strip()))
                layout.addWidget(box)
                boxes.append(box)
            elif part.strip():
                if boxes:
                    # Set the text apart from the checkboxes above it
                    layout.addSpacing(10)
                layout.addWidget(rich_label(part))
    return widget, boxes


def status_row(done, text):
    mark, color = ("&#10003;", DONE_COLOR) if done else ("&#10007;", TODO_COLOR)
    return f'<span style="color: {color}; font-weight: bold">{mark}&nbsp; {text}</span>'


def path_states(items):
    return [(name, path.exists()) for name, path in items]


def status_html(states):
    lines = []
    for name, done in states:
        lines.append(status_row(done, f"{name}: {'found' if done else 'missing'}"))
    return '<p style="margin: 0">' + "<br>".join(lines) + "</p>"


def shown_wallpapers():
    """The pictures that desktops are showing now, from Plasma's settings."""
    try:
        lines = APPLETSRC.read_text(encoding="utf-8").splitlines()
    except OSError:
        return []
    image_desktops = set()
    images = {}
    group = ""
    for line in lines:
        if line.startswith("["):
            group = line
        elif line == "wallpaperplugin=org.kde.image":
            image_desktops.add(group)
        elif line.startswith("Image=") and group.endswith(
            "[Wallpaper][org.kde.image][General]"
        ):
            images[group.split("[Wallpaper]")[0]] = line.removeprefix("Image=")
    return [image for desktop, image in images.items() if desktop in image_desktops]


def status_panel():
    """The boxed label at the bottom of a page that shows what is done."""
    label = rich_label("")
    label.setStyleSheet(
        "QLabel { background-color: #181818; border: 1px solid #444;"
        " border-radius: 6px; padding: 8px 12px; }"
    )
    return label


def extension_state():
    """Return "installed", "disabled" or "not found" for browser-mojo."""
    for file in CHROMIUM_PREFS:
        try:
            prefs = json.loads(file.read_text(encoding="utf-8"))
            entries = prefs["extensions"]["settings"].values()
        except (OSError, ValueError, KeyError):
            # Chromium has not run yet, or has no extensions
            continue
        for entry in entries:
            if entry.get("path") == str(EXTENSION):
                return "disabled" if entry.get("disable_reasons") else "installed"
    return "not found"


def extension_html(state):
    text = "installed but disabled" if state == "disabled" else state
    row = status_row(state == "installed", f"browser-mojo: {text}")
    return f'<p style="margin: 0">{row}</p>'


class Page(QWizardPage):
    def __init__(self, name):
        super().__init__()
        self.name = name
        self.layout = QVBoxLayout(self)
        self.layout.setContentsMargins(48, 40, 48, 40)
        self.layout.setSpacing(16)
        self.body, self.boxes = page_widget(read_page(name))
        self.layout.addWidget(self.body)

    @property
    def fulfilled(self):
        return True

    def isComplete(self):
        return PREVIEW or self.fulfilled

    def refresh(self):
        """Look again at what the page depends on."""

    def finish_layout(self):
        self.layout.addStretch()

    def add_status_section(self):
        """Add the Status heading and panel at the bottom of the page."""
        # The stretch comes first, so the section sits at the bottom
        self.finish_layout()
        self.heading = rich_label(STATUS_HEADING)
        self.status = status_panel()
        section = QVBoxLayout()
        section.setSpacing(8)
        section.addWidget(self.heading)
        section.addWidget(self.status)
        self.layout.addLayout(section)

    def reload(self):
        body, boxes = page_widget(read_page(self.name))
        # Keep the ticks, matched by position
        for old, new in zip(self.boxes, boxes):
            new.setChecked(old.isChecked())
        self.layout.replaceWidget(self.body, body)
        self.body.hide()
        self.body.deleteLater()
        self.body, self.boxes = body, boxes


class ChecklistPage(Page):
    """A page of checkboxes to tick.

    Nothing else is checked. It is fulfilled once every box is ticked, once Next
    was clicked here before (saved in the marker file), or once all the proof
    items exist.
    """

    def __init__(self, name, marker, proof=()):
        super().__init__(name)
        self.marker = marker
        self.proof = proof
        self.finish_layout()
        self.watch_boxes()

    def watch_boxes(self):
        for box in self.boxes:
            box.toggled.connect(self.completeChanged)

    def validatePage(self):
        # Runs when Next is clicked
        if not PREVIEW:
            try:
                self.marker.parent.mkdir(parents=True, exist_ok=True)
                self.marker.touch()
            except OSError as error:
                print(f"Could not save {self.name}: {error}", file=sys.stderr)
        return True

    def reload(self):
        super().reload()
        self.watch_boxes()
        self.completeChanged.emit()

    def tick_all(self):
        for box in self.boxes:
            box.setChecked(True)

    def done_before(self):
        # all() of an empty list is true, so an empty proof must not count
        return self.marker.exists() or bool(self.proof) and all_exist(self.proof)

    @property
    def fulfilled(self):
        return self.done_before() or all(box.isChecked() for box in self.boxes)


class CheckedPage(Page):
    """A page fulfilled once all its items exist, listed in a status panel."""

    def __init__(self, name, items):
        super().__init__(name)
        self.items = items
        self.shown = None

    def add_status(self):
        self.add_status_section()
        self.refresh()

    def states(self):
        return path_states(self.items)

    @property
    def fulfilled(self):
        return all(done for _, done in self.states())

    def reload(self):
        super().reload()
        self.heading.setText(styled(STATUS_HEADING))
        self.shown = None
        self.refresh()

    def refresh(self):
        html = status_html(self.states())
        if html != self.shown:
            self.shown = html
            self.status.setText(styled(html))
            self.completeChanged.emit()


class SetupPage(CheckedPage):
    """A page with a button that runs one part of the setup in a terminal."""

    def __init__(self, name, items, label, command):
        super().__init__(name, items)
        self.button = QPushButton(label)
        if not PREVIEW:
            self.button.clicked.connect(self.run_setup)
        self.place_button()

        self.command = command
        self.process = QProcess(self)
        self.process.finished.connect(self.setup_ended)
        self.process.errorOccurred.connect(self.setup_error)
        self.add_status()

    def place_button(self):
        """Put the button at the <button></button> tag, or under the text."""
        layout = self.body.button_slot or self.layout
        layout.addWidget(self.button, alignment=Qt.AlignmentFlag.AlignLeft)

    def reload(self):
        super().reload()
        # The old text, and any button inside it, is about to be deleted
        if self.body.button_slot:
            self.place_button()

    def running(self):
        return self.process.state() != QProcess.ProcessState.NotRunning

    def refresh(self):
        super().refresh()
        # Nothing left to do once every item exists
        self.button.setEnabled(not self.running() and not self.fulfilled)

    def run_setup(self):
        self.button.setEnabled(False)
        # Closing the wizard would end the service, and the terminal with it
        self.wizard().button(QWizard.WizardButton.CancelButton).setEnabled(False)
        # --nofork keeps konsole in the foreground until the setup ends
        self.process.start("konsole", ["--nofork", "-e", *self.command])

    def setup_ended(self):
        self.wizard().button(QWizard.WizardButton.CancelButton).setEnabled(True)
        self.refresh()

    def setup_error(self, error):
        # "finished" is not emitted when the program cannot start
        if error == QProcess.ProcessError.FailedToStart:
            self.setup_ended()


class WallpaperPage(SetupPage):
    """Fulfilled once a desktop shows each of the two pictures."""

    def states(self):
        images = shown_wallpapers()
        return [
            (name, any(image.endswith(path) for image in images))
            for name, path in self.items
        ]


class PrinterPage(SetupPage):
    """Fulfilled once both drivers are installed, or the step was skipped."""

    def __init__(self, name, items, label, command):
        self.skip_button = None
        super().__init__(name, items, label, command)
        self.skip_button = QPushButton("Skip on this install")
        if not PREVIEW:
            self.skip_button.clicked.connect(self.skip)
        # Under the install button
        self.layout.insertWidget(
            self.layout.indexOf(self.button) + 1,
            self.skip_button,
            alignment=Qt.AlignmentFlag.AlignLeft,
        )
        self.refresh()

    def installed(self):
        return all_exist(self.items)

    @property
    def fulfilled(self):
        return self.installed() or PRINTER_SKIPPED.exists()

    def refresh(self):
        super().refresh()
        # A skipped step can still be installed later
        self.button.setEnabled(not self.running() and not self.installed())
        if self.skip_button:
            self.skip_button.setEnabled(not self.running() and not self.fulfilled)

    def skip(self):
        try:
            PRINTER_SKIPPED.parent.mkdir(parents=True, exist_ok=True)
            PRINTER_SKIPPED.touch()
        except OSError as error:
            print(f"Could not save the skip: {error}", file=sys.stderr)
            return
        self.refresh()
        self.completeChanged.emit()
        self.wizard().next()


class ExtensionPage(Page):
    """A page fulfilled once browser-mojo is loaded in Chromium."""

    def __init__(self, name):
        super().__init__(name)
        self.shown = None
        self.add_status_section()
        self.refresh()

    @property
    def fulfilled(self):
        return extension_state() == "installed"

    def reload(self):
        super().reload()
        self.heading.setText(styled(STATUS_HEADING))
        self.shown = None
        self.refresh()

    def refresh(self):
        html = extension_html(extension_state())
        if html != self.shown:
            self.shown = html
            self.status.setText(styled(html))
            self.completeChanged.emit()


class Wizard(QWizard):
    def __init__(self, setup_command):
        super().__init__()
        self.setWindowTitle("PaulboCo Setup" + (" (preview)" if PREVIEW else ""))
        self.setWizardStyle(QWizard.WizardStyle.ModernStyle)
        self.setButtonText(QWizard.WizardButton.CancelButton, "Close")
        self.setButtonText(QWizard.WizardButton.FinishButton, "Reboot to finish")

        # A GitHub login shows the accounts were set up, since that login needs them
        self.firefox = ChecklistPage("1-firefox.html", FIREFOX_DONE, GITHUB)
        self.chromium = ChecklistPage("2-chromium.html", CHROMIUM_DONE, GITHUB)

        self.github = SetupPage(
            "3-github.html", GITHUB, "Log in to GitHub", [setup_command, "login"]
        )

        self.clones = SetupPage(
            "4-clone.html", CLONES, "Clone repos", [setup_command, "clone"]
        )

        self.dark_reader = ChecklistPage("5-dark-reader.html", DARK_READER_DONE)

        self.licenses = SetupPage(
            "6-licenses.html",
            LICENSES,
            "Install licenses",
            [setup_command, "licenses"],
        )

        self.extension = ExtensionPage("7-browser-mojo.html")

        self.wallpapers = WallpaperPage(
            "8-wallpapers.html",
            WALLPAPERS,
            "Install wallpapers",
            [setup_command, "wallpapers"],
        )

        self.printer = PrinterPage(
            "9-printer.html",
            DRIVERS,
            "Install printer and scanner",
            [setup_command, "printer"],
        )

        self.finished = Page("10-finished.html")
        self.finished.finish_layout()

        self.steps = (
            self.firefox,
            self.chromium,
            self.github,
            self.clones,
            self.dark_reader,
            self.licenses,
            self.extension,
            self.wallpapers,
            self.printer,
        )

        for page in (*self.steps, self.finished):
            self.addPage(page)

        # Notice files that appear or change while the wizard is open
        self.timer = QTimer(self)
        for page in self.steps:
            self.timer.timeout.connect(page.refresh)
        self.timer.start(1000)

        if PREVIEW:
            self.saved = self.file_times()
            self.watcher = QTimer(self)
            self.watcher.timeout.connect(self.reload_if_saved)
            self.watcher.start(500)

        self.resize(700, 680)

    def file_times(self):
        return {path.name: path.stat().st_mtime_ns for path in PAGES.iterdir()}

    def reload_if_saved(self):
        try:
            times = self.file_times()
            if times == self.saved:
                return
            for page_id in self.pageIds():
                self.page(page_id).reload()
            self.saved = times
        except OSError:
            # An editor may be in the middle of replacing a file; try again
            pass

    def all_fulfilled(self):
        return all(page.fulfilled for page in self.steps)

    def open_first_unfulfilled(self):
        """Go to the first unfulfilled step, so that Back still works."""
        self.restart()
        if PREVIEW:
            return
        for page in (self.firefox, self.chromium, self.dark_reader):
            if page.done_before():
                page.tick_all()
        for page in self.steps:
            if not page.fulfilled:
                break
            self.next()

    def running(self):
        return any(
            page.running()
            for page in (
                self.github,
                self.clones,
                self.licenses,
                self.wallpapers,
                self.printer,
            )
        )

    def accept(self):
        # The last page's button. execute() waits for the request to be sent, so
        # the service does not end (and take busctl with it) before then.
        if not PREVIEW and QProcess.execute(REBOOT[0], REBOOT[1:]) != 0:
            QMessageBox.critical(
                self, self.windowTitle(), "Reboot failed. Reboot from the menu."
            )
        super().accept()

    def reject(self):
        # Close button and Escape
        if not self.running():
            super().reject()

    def closeEvent(self, event):
        if self.running():
            event.ignore()
        else:
            super().closeEvent(event)


def main():
    app = QApplication(sys.argv)
    wizard = Wizard(sys.argv[1])
    # Every step done: nothing to show at this login
    if not PREVIEW and wizard.all_fulfilled():
        return
    wizard.open_first_unfulfilled()
    wizard.show()
    app.exec()


if __name__ == "__main__":
    main()

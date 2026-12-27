"""PaulboCo setup wizard, started by paulboco-setup-wizard.nix.

Usage: paulboco-setup-wizard.py SETUP_COMMAND PAGES_DIR [--preview]

SETUP_COMMAND is run in Konsole with the argument "login" (the "Log in to GitHub"
button) or "clone" (the "Clone repos" button).
PAGES_DIR holds the text of each page (*.html) and the shared style.css.
The HTML and CSS are limited to Qt's rich text subset. One addition: a line
holding <checkbox>Label</checkbox> becomes a checkbox that can be clicked. On page
1, Next stays disabled until every checkbox is ticked.

--preview is for editing the pages (see scripts/wizard-preview.sh): every page is
reachable, the two setup buttons do nothing, "Reboot to finish" does not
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
]
LICENSES = [
    ("Sublime Text license", CONFIG / "sublime-text/Local/License.sublime_license"),
    ("Sublime Merge license", CONFIG / "sublime-merge/Local/License.sublime_license"),
]

# Chromium's record of each extension, keyed by ID. It is saved with a short delay.
CHROMIUM_PREFS = CONFIG / "chromium/Default/Preferences"
EXTENSION = HOME / ".extensions/browser-mojo"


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

    Returns the widget and its checkboxes.
    """
    widget = QWidget()
    layout = QVBoxLayout(widget)
    layout.setContentsMargins(0, 0, 0, 0)
    layout.setSpacing(6)
    boxes = []
    # split() alternates between HTML and checkbox labels
    for index, part in enumerate(CHECKBOX.split(source)):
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


def status_html(items):
    lines = []
    for name, path in items:
        done = path.exists()
        lines.append(status_row(done, f"{name}: {'found' if done else 'missing'}"))
    return '<p style="margin: 0">' + "<br>".join(lines) + "</p>"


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
    try:
        prefs = json.loads(CHROMIUM_PREFS.read_text(encoding="utf-8"))
        entries = prefs["extensions"]["settings"].values()
    except (OSError, ValueError, KeyError):
        # Chromium has not run yet, or has no extensions
        return "not found"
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
    """A page that keeps Next disabled until every checkbox is ticked.

    Nothing else is checked.
    """

    def __init__(self, name):
        super().__init__(name)
        self.finish_layout()
        self.watch_boxes()

    def watch_boxes(self):
        for box in self.boxes:
            box.toggled.connect(self.completeChanged)

    def reload(self):
        super().reload()
        self.watch_boxes()
        self.completeChanged.emit()

    def tick_all(self):
        for box in self.boxes:
            box.setChecked(True)

    def isComplete(self):
        return PREVIEW or all(box.isChecked() for box in self.boxes)


class CheckedPage(Page):
    """A page that keeps Next disabled until all its items exist."""

    def __init__(self, name, items):
        super().__init__(name)
        self.items = items
        self.shown = None

    def add_status(self):
        self.add_status_section()
        self.refresh()

    def isComplete(self):
        return PREVIEW or all_exist(self.items)

    def reload(self):
        super().reload()
        self.heading.setText(styled(STATUS_HEADING))
        self.shown = None
        self.refresh()

    def refresh(self):
        html = status_html(self.items)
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
        self.layout.addWidget(self.button, alignment=Qt.AlignmentFlag.AlignLeft)

        self.command = command
        self.process = QProcess(self)
        self.process.finished.connect(self.setup_ended)
        self.process.errorOccurred.connect(self.setup_error)
        self.add_status()

    def running(self):
        return self.process.state() != QProcess.ProcessState.NotRunning

    def refresh(self):
        super().refresh()
        # Nothing left to do once every item exists
        self.button.setEnabled(not self.running() and not all_exist(self.items))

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


class ExtensionPage(Page):
    """A page that reports whether browser-mojo is loaded. Nothing is blocked."""

    def __init__(self, name):
        super().__init__(name)
        self.shown = None
        self.add_status_section()
        self.refresh()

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


class Wizard(QWizard):
    def __init__(self, setup_command):
        super().__init__()
        self.setWindowTitle("PaulboCo Setup" + (" (preview)" if PREVIEW else ""))
        self.setWizardStyle(QWizard.WizardStyle.ModernStyle)
        self.setButtonText(QWizard.WizardButton.CancelButton, "Close")
        self.setButtonText(QWizard.WizardButton.FinishButton, "Reboot to finish")

        self.accounts = ChecklistPage("1-accounts.html")

        self.github = SetupPage(
            "2-github.html", GITHUB, "Log in to GitHub", [setup_command, "login"]
        )

        self.clones = SetupPage(
            "3-clone.html", CLONES, "Clone repos", [setup_command, "clone"]
        )

        self.licenses = CheckedPage("4-licenses.html", LICENSES)
        self.licenses.add_status()

        self.extension = ExtensionPage("5-extension.html")

        self.wallpapers = Page("6-wallpapers.html")
        self.wallpapers.finish_layout()

        pages = (
            self.accounts,
            self.github,
            self.clones,
            self.licenses,
            self.extension,
            self.wallpapers,
        )
        for page in pages:
            self.addPage(page)

        # Notice files that appear or change while the wizard is open
        self.timer = QTimer(self)
        self.timer.timeout.connect(self.github.refresh)
        self.timer.timeout.connect(self.clones.refresh)
        self.timer.timeout.connect(self.licenses.refresh)
        self.timer.timeout.connect(self.extension.refresh)
        self.timer.start(1000)

        if PREVIEW:
            self.saved = self.file_times()
            self.watcher = QTimer(self)
            self.watcher.timeout.connect(self.reload_if_saved)
            self.watcher.start(500)

        self.resize(700, 580)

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

    def open_first_unfinished(self):
        """Go to the first unfinished step, so that Back still works.

        The account logins cannot be detected, so page 1 shows until GitHub is
        logged in. After that it counts as done.
        """
        self.restart()
        if PREVIEW or not all_exist(GITHUB):
            return
        self.accounts.tick_all()
        self.next()
        self.next()
        if all_exist(CLONES):
            self.next()

    def running(self):
        return self.github.running() or self.clones.running()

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
    wizard.open_first_unfinished()
    wizard.show()
    app.exec()


if __name__ == "__main__":
    main()

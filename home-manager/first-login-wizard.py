"""First-login setup wizard, started by first-login-reminder.nix.

Usage: first-login-wizard.py SETUP_COMMAND

SETUP_COMMAND is run in Konsole by the "Log in and clone" button.
"""

import sys
from pathlib import Path

from PySide6.QtCore import QProcess, Qt, QTimer
from PySide6.QtWidgets import (
    QApplication,
    QLabel,
    QPushButton,
    QVBoxLayout,
    QWizard,
    QWizardPage,
)

HOME = Path.home()
CONFIG = HOME / ".config"

# (label, path that exists once the step is done)
CLONES = [
    ("Sublime Text settings", CONFIG / "sublime-text/.git"),
    ("browser-mojo", HOME / ".extensions/browser-mojo/.git"),
]
LICENSES = [
    ("Sublime Text license", CONFIG / "sublime-text/Local/License.sublime_license"),
    ("Sublime Merge license", CONFIG / "sublime-merge/Local/License.sublime_license"),
]

STYLE = """
<style>
body { color: #ddd; }
h2 { margin-top: 0; margin-bottom: 12px; color: #9fb; }
strong { color: #9fb; }
li { margin-bottom: 6px; }
code {
    font-family: monospace;
    font-size: 9.25pt;
    color: #3f6;
    background-color: #181818;
}
</style>
"""


def all_exist(items):
    return all(path.exists() for _, path in items)


def rich_label(body):
    label = QLabel(STYLE + body)
    label.setTextFormat(Qt.TextFormat.RichText)
    label.setWordWrap(True)
    return label


def status_html(items):
    lines = []
    for name, path in items:
        if path.exists():
            lines.append(f"<strong>&#10003; {name}: found</strong>")
        else:
            lines.append(f"&#10007; {name}: missing")
    return "<p>" + "<br>".join(lines) + "</p>"


class Page(QWizardPage):
    def __init__(self, body):
        super().__init__()
        self.layout = QVBoxLayout(self)
        self.layout.addWidget(rich_label(body))

    def finish_layout(self):
        self.layout.addStretch()


class ConfirmPage(Page):
    """A page that keeps Next disabled until Done is clicked. Nothing is checked."""

    def __init__(self, body):
        super().__init__(body)
        self.done = False
        self.button = QPushButton("Done")
        self.button.clicked.connect(self.mark_done)
        self.layout.addWidget(self.button, alignment=Qt.AlignmentFlag.AlignLeft)
        self.finish_layout()

    def mark_done(self):
        self.done = True
        self.button.setEnabled(False)
        self.completeChanged.emit()

    def isComplete(self):
        return self.done


class CheckedPage(Page):
    """A page that keeps Next disabled until all its items exist."""

    def __init__(self, body, items):
        super().__init__(body)
        self.items = items
        self.status = rich_label("")
        self.shown = None

    def add_status(self):
        self.layout.addWidget(self.status)
        self.finish_layout()
        self.refresh()

    def isComplete(self):
        return all_exist(self.items)

    def refresh(self):
        html = status_html(self.items)
        if html != self.shown:
            self.shown = html
            self.status.setText(STYLE + html)
            self.completeChanged.emit()


class ClonePage(CheckedPage):
    def __init__(self, setup_command):
        super().__init__(
            """
            <h2>Log in to GitHub and clone</h2>
            <p>Quit <strong>Sublime Text</strong> if it is open, then click
            <strong>Log in and clone</strong>. A terminal opens and:</p>
            <ul>
            <li>Logs in to GitHub (a code appears: enter it at
            <code>github.com/login/device</code>)</li>
            <li>Restores the Sublime Text settings</li>
            <li>Clones browser-mojo</li>
            </ul>
            """,
            CLONES,
        )
        self.button = QPushButton("Log in and clone")
        self.button.clicked.connect(self.run_setup)
        self.layout.addWidget(self.button, alignment=Qt.AlignmentFlag.AlignLeft)

        self.setup_command = setup_command
        self.process = QProcess(self)
        self.process.finished.connect(self.setup_ended)
        self.process.errorOccurred.connect(self.setup_error)
        self.add_status()

    def running(self):
        return self.process.state() != QProcess.ProcessState.NotRunning

    def run_setup(self):
        self.button.setEnabled(False)
        # Closing the wizard would end the service, and the terminal with it
        self.wizard().button(QWizard.WizardButton.CancelButton).setEnabled(False)
        # --nofork keeps konsole in the foreground until the setup ends
        self.process.start("konsole", ["--nofork", "-e", self.setup_command])

    def setup_ended(self):
        self.button.setEnabled(True)
        self.wizard().button(QWizard.WizardButton.CancelButton).setEnabled(True)
        self.refresh()

    def setup_error(self, error):
        # "finished" is not emitted when the program cannot start
        if error == QProcess.ProcessError.FailedToStart:
            self.setup_ended()


class Wizard(QWizard):
    def __init__(self, setup_command):
        super().__init__()
        self.setWindowTitle("First Login Setup")
        self.setWizardStyle(QWizard.WizardStyle.ModernStyle)
        self.setButtonText(QWizard.WizardButton.CancelButton, "Close")

        self.accounts = ConfirmPage(
            """
            <h2>Log in to your accounts</h2>
            <ul>
            <li><strong>Firefox</strong>: Bitwarden, Gmail</li>
            <li><strong>Chromium</strong>: Bitwarden, GitHub, Claude</li>
            </ul>
            <p>Do this first. The GitHub login on the next page happens in
            Chromium, where Bitwarden fills it in.</p>
            <p>Click <strong>Done</strong> when you are logged in.</p>
            """
        )

        self.clones = ClonePage(setup_command)

        self.licenses = CheckedPage(
            """
            <h2>Enter your licenses</h2>
            <p>Enter your <strong>Sublime Text</strong> and
            <strong>Sublime Merge</strong> licenses
            (Help &gt; Enter License in each).</p>
            <p><strong>Optional:</strong> For MarkdownPreview</p>
            <ol>
            <li>Quit <strong>Sublime Text</strong> if it is open</li>
            <li>Run <code>sublime-text-online</code></li>
            <li>Run <code>Package Control: Satisfy Libraries</code></li>
            <li>Quit Sublime Text, then start it normally</li>
            </ol>
            """,
            LICENSES,
        )
        self.licenses.add_status()

        extension = Page(
            """
            <h2>Load browser-mojo in Chromium</h2>
            <ol>
            <li>Open <code>chrome://extensions</code></li>
            <li>Turn on <strong>Developer mode</strong></li>
            <li>Click <strong>Load unpacked</strong></li>
            <li>Pick <code>~/.extensions/browser-mojo</code></li>
            </ol>
            """
        )
        extension.finish_layout()

        for page in (self.accounts, self.clones, self.licenses, extension):
            self.addPage(page)

        # Notice files that appear while the wizard is open
        self.timer = QTimer(self)
        self.timer.timeout.connect(self.clones.refresh)
        self.timer.timeout.connect(self.licenses.refresh)
        self.timer.start(1000)

        self.resize(560, 460)

    def open_first_unfinished(self):
        """Go to the first unfinished step, so that Back still works.

        The account logins cannot be detected, so page 1 shows until the
        clones exist. After that it counts as done.
        """
        self.restart()
        if all_exist(CLONES):
            self.accounts.mark_done()
            self.next()
            self.next()

    def reject(self):
        # Close button and Escape
        if not self.clones.running():
            super().reject()

    def closeEvent(self, event):
        if self.clones.running():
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

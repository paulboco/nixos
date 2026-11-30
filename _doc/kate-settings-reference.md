# Kate Settings Reference (`~/.config/katerc`)

Verified against current `master` sources: Kate application settings (`apps/lib/katemainwindow.cpp`, `apps/lib/kateconfigdialog.cpp`) and the KTextEditor engine (`src/utils/kateconfig.cpp`). Kate has no `.kcfg` schema, so these come from the default values in the C++ code. Descriptions are my paraphrase of the key names.

Some defaults depend on the app: `KateApp::isKate()` / `KateApp::isKWrite()`. This file lists the Kate value, and notes where KWrite differs.

## `[General]` (Kate application)

| Key | Type | Default | Possible values | Description |
|---|---|---|---|---|
| `Close documents with window` | boolean | `true` | `true`, `false` | Close documents when the window closes. |
| `Modified Notification` | boolean | `false` | `true`, `false` | Warn when open files change on disk. |
| `Close After Last` | boolean | `false` (`true` in KWrite) | `true`, `false` | Quit when the last document closes. |
| `Save Meta Infos` | boolean | `true` | `true`, `false` | Remember cursor position, folding and bookmarks. |
| `Days Meta Infos` | integer | `30` | Days | How long to keep meta info for closed files. |
| `Stash unsaved file changes` | boolean | `false` | `true`, `false` | Keep unsaved buffers across restarts. |
| `Stash new unsaved files` | boolean | `true` | `true`, `false` | Also stash new, never-saved files. |
| `Show Full Path in Title` | boolean | `false` | `true`, `false` | Show the full path in the title bar. |
| `Show Status Bar` | boolean | `true` | `true`, `false` | Show the status bar. |
| `Show Tab Bar` | boolean | `true` | `true`, `false` | Show the tab bar. |
| `Show Url Nav Bar` | boolean | `true` (`false` in KWrite) | `true`, `false` | Show the path navigation bar above the editor. |
| `Show Menu Bar` | boolean | `true` (`false` in KWrite) | `true`, `false` | Show the menu bar. |
| `Mouse back button action` | integer | `0` | Action index | Action for the mouse back button. |
| `Mouse forward button action` | integer | `0` | Action index | Action for the mouse forward button. |
| `Last Session` | string | (none) | Session name | Last used session (written by Kate). |
| `Kate PATH` | string | (empty) | Path list | Extra `PATH` for Kate. |
| `SDI Mode` | boolean | `false` | `true`, `false` | Single document interface mode. |
| `Show output view for message type` | integer | `1` | Message type index | Which message types open the output view. |
| `Output History Limit` | integer | `100` | Positive integer | Output history size. |
| `Sync section size with tab positions` | boolean | `false` | `true`, `false` | Align sidebar section sizes with tab positions. |
| `Show text for left and right sidebar` | boolean | `false` | `true`, `false` | Show text labels on sidebar buttons. |
| `Icon size for left and right sidebar buttons` | integer | `32` | Pixels | Sidebar button icon size. |
| `Tabbar Tab Limit` | integer | `0` | Positive integer | Maximum tabs shown. |
| `Auto Hide Tabs` | boolean | `false` (`true` in KWrite) | `true`, `false` | Hide tabs when only one document is open. |
| `Show Tabs Close Button` | boolean | `true` | `true`, `false` | Show a close button on tabs. |
| `Expand Tabs` | boolean | `false` | `true`, `false` | Expand tabs to fill the bar. |
| `Tab Double Click New Document` | boolean | `true` | `true`, `false` | Double-click the tab bar to create a document. |
| `Tab Middle Click Close Document` | boolean | `true` | `true`, `false` | Middle-click a tab to close it. |
| `Allow Tab Scrolling` | boolean | `true` | `true`, `false` | Allow scrolling the tab bar. |
| `Elide Tab Text` | boolean | `false` | `true`, `false` | Shorten long tab titles. |
| `Open New Tab To The Right Of Current` | boolean | `false` | `true`, `false` | Open new tabs next to the current tab. |
| `Cycle To First Tab` | boolean | `true` | `true`, `false` | Wrap from the last tab to the first. |
| `Diff Show Style` | integer | `0` | Style index | Diff display style. |
| `Show Symbol In Navigation Bar` | boolean | `true` | `true`, `false` | Show the current symbol in the navigation bar. |
| `Diagnostics Limit` | integer | `12000` | Positive integer | Maximum diagnostics shown. |
| `Diagnostics Inline Messages` | boolean | `false` | `true`, `false` | Show diagnostics inline. |
| `Output With Date` | boolean | `false` | `true`, `false` | Prefix output messages with the date. |
| `Enable Context ToolView` | boolean | `false` | `true`, `false` | Enable the context tool view. |
| `Restore Window Configuration` | boolean | `true` | `true`, `false` | Restore window layout on start. |
| `Startup Session` | string | `manual` | Session mode name | Which session to open at startup. |
| `Show welcome view for new window` | boolean | `true` | `true`, `false` | Show the welcome view in new windows. |
| `Recent File List Entry Count` | integer | `10` | Positive integer | Entries in the recent files list. |

## `[KTextEditor Editor]`

| Key | Type | Default | Possible values | Description |
|---|---|---|---|---|
| `Encoding Prober Type` | enum | `KEncodingProber::Universal` | `KEncodingProber::ProberType` values | Encoding detection mode. |
| `Fallback Encoding` | string | Latin-1 (`ISO-8859-1`) | Encoding name | Encoding used when detection fails. |

## `[KTextEditor Document]`

| Key | Type | Default | Possible values | Description |
|---|---|---|---|---|
| `Tab Width` | integer | `4` | Positive integer | Width of a tab character. |
| `Indentation Width` | integer | `4` | Positive integer | Indent width. |
| `On-The-Fly Spellcheck` | boolean | `false` | `true`, `false` | Check spelling while typing. |
| `Indent On Text Paste` | boolean | `true` | `true`, `false` | Re-indent pasted text. |
| `ReplaceTabsDyn` | boolean | `true` | `true`, `false` | Insert spaces instead of tab characters. |
| `Backup Local` | boolean | `false` | `true`, `false` | Back up local files on save. |
| `Backup Remote` | boolean | `false` | `true`, `false` | Back up remote files on save. |
| `Backup Prefix` | string | (empty) | Any text | Backup file name prefix. |
| `Backup Suffix` | string | `~` | Any text | Backup file name suffix. |
| `Indentation Mode` | string | `normal` | An indenter name | Indentation mode. |
| `Tab Handling` | integer | `KateDocumentConfig::tabSmart` | Tab handling mode | What the Tab key does. |
| `Word Wrap` | boolean | `false` | `true`, `false` | Static word wrap. |
| `Word Wrap Column` | integer | `80` | Positive integer | Static word wrap column. |
| `PageUp/PageDown Moves Cursor` | boolean | `false` | `true`, `false` | Page keys move the cursor. |
| `Smart Home` | boolean | `true` | `true`, `false` | Home goes to first non-space first. |
| `Show Tabs` | boolean | `true` | `true`, `false` | Show tab characters. |
| `Indent On Tab` | boolean | `true` | `true`, `false` | Tab indents the selection or line. |
| `Keep Extra Spaces` | boolean | `false` | `true`, `false` | Keep extra spaces when indenting. |
| `Indent On Backspace` | boolean | `true` | `true`, `false` | Backspace removes indentation. |
| `Show Spaces` | integer | `KateDocumentConfig::None` | Show-spaces mode | Visualize whitespace. |
| `Trailing Marker Size` | integer | `1` | Positive integer | Size of the trailing-space marker. |
| `Remove Spaces` | integer | `1` | Remove-spaces mode | Strip trailing spaces on save. |
| `Newline at End of File` | boolean | `true` | `true`, `false` | Add a newline at end of file on save. |
| `Overwrite Mode` | boolean | `false` | `true`, `false` | Overwrite instead of insert. |
| `Encoding` | string | `UTF-8` | Encoding name | Default encoding. |
| `End of Line` | integer | `0` | Line ending index | Default line ending. |
| `Allow End of Line Detection` | boolean | `true` | `true`, `false` | Detect line endings automatically. |
| `BOM` | boolean | `false` | `true`, `false` | Write a byte order mark. |
| `Swap File Mode` | integer | `KateDocumentConfig::EnableSwapFile` | Swap file mode | Swap file behavior. |
| `Swap Directory` | string | (empty) | Folder path | Swap file folder. |
| `Swap Sync Interval` | integer | `15` | Seconds | Swap file sync interval. |
| `Line Length Limit` | integer | `10000` | Positive integer | Maximum line length before wrapping. |
| `Camel Cursor` | boolean | `false` | `true`, `false` | Cursor stops at camelCase boundaries. |
| `Auto Detect Indent` | boolean | `true` | `true`, `false` | Detect indentation from the file. |
| `Auto Save` | boolean | `false` | `true`, `false` | Save automatically. |
| `Auto Save On Focus Out` | boolean | `false` | `true`, `false` | Save when the editor loses focus. |
| `Auto Save Interval` | integer | `0` | Seconds | Auto-save interval. |
| `Auto Reload If State Is In Version Control` | boolean | `true` | `true`, `false` | Reload files when version control state changes. |
| `Auto Reload If Any External Changes Occurs` | boolean | `false` | `true`, `false` | Reload on any external change. |
| `Use Editor Config` | boolean | `true` | `true`, `false` | Honor `.editorconfig` files. |
| `Use First Line As Doc Name` | boolean | `true` | `true`, `false` | Name unsaved documents from their first line. |

## `[KTextEditor View]`

| Key | Type | Default | Possible values | Description |
|---|---|---|---|---|
| `Allow Mark Menu` | boolean | `true` | `true`, `false` | Allow the mark menu. |
| `Auto Brackets` | boolean | `true` | `true`, `false` | Auto-close brackets. |
| `Auto Center Lines` | integer | `0` | Line count | Lines kept around the cursor. |
| `Auto Completion` | boolean | `true` | `true`, `false` | Invoke completion automatically. |
| `Auto Completion Preselect First Entry` | boolean | `true` | `true`, `false` | Preselect the first completion entry. |
| `Backspace Remove Composed Characters` | boolean | `false` | `true`, `false` | Backspace removes composed characters at once. |
| `Bookmark Menu Sorting` | integer | `0` | Sort mode | Bookmark menu order. |
| `Chars To Enclose Selection` | string | `<>(){}[]'"` | Characters | Characters that wrap a selection. |
| `Max Clipboard History Entries` | integer | `20` | Positive integer | Clipboard history size. |
| `Default Mark Type` | integer | `KTextEditor::Document::markType01` | Mark type | Default bookmark type. |
| `Dynamic Word Wrap Align Indent` | integer | `80` | Positive integer | Alignment for dynamic wrap indent. |
| `Dynamic Word Wrap Indicators` | integer | `1` | Indicator mode | Dynamic wrap indicator behavior. |
| `Dynamic Wrap not at word boundaries` | boolean | `false` | `true`, `false` | Wrap anywhere, not only at word boundaries. |
| `Dynamic Word Wrap At Static Marker` | boolean | `false` | `true`, `false` | Wrap at the static marker column. |
| `Dynamic Word Wrap` | boolean | `true` | `true`, `false` | Wrap long lines in the view. |
| `Enter To Insert Completion` | boolean | `true` | `true`, `false` | Enter accepts a completion. |
| `Fold First Line` | boolean | `false` | `true`, `false` | Fold the first line of a block. |
| `Input Mode` | integer | `0` | Input mode index | Normal or Vi mode. |
| `Keyword Completion` | boolean | `true` | `true`, `false` | Complete keywords. |
| `Maximum Search History Size` | integer | `100` | Positive integer | Search history size. |
| `Mouse Paste At Cursor Position` | boolean | `false` | `true`, `false` | Middle-click pastes at the cursor. |
| `Persistent Selection` | boolean | `false` | `true`, `false` | Keep selection when typing or moving. |
| `Scroll Bar Mini Map Width` | integer | `60` | Pixels | Minimap width. |
| `Search/Replace Flags` | integer | `IncFromCursor \| PowerMatchCase \| PowerModePlainText` | Bit flags | Default search and replace flags. |
| `Enable Tab completion` | boolean | `false` | `true`, `false` | Tab accepts completions. |
| `Bracket Match Preview` | boolean | `false` | `true`, `false` | Preview the matching bracket. |
| `Folding Bar` | boolean | `true` | `true`, `false` | Show the folding bar. |
| `Folding Preview` | boolean | `true` | `true`, `false` | Preview folded code on hover. |
| `Icon Bar` | boolean | `false` | `true`, `false` | Show the icon border. |
| `Show Line Count` | boolean | `false` | `true`, `false` | Show total line count. |
| `Line Modification` | boolean | `true` | `true`, `false` | Mark modified and saved lines. |
| `Line Numbers` | boolean | `true` | `true`, `false` | Show line numbers. |
| `Scroll Bar Marks` | boolean | `false` | `true`, `false` | Show marks on the scrollbar. |
| `Scroll Bar MiniMap` | boolean | `true` | `true`, `false` | Show the minimap. |
| `Scroll Bar Mini Map All` | boolean | `true` | `true`, `false` | Minimap shows the whole document. |
| `Scroll Bar Preview` | boolean | `true` | `true`, `false` | Preview text on scrollbar hover. |
| `Show Scrollbars` | integer | `AlwaysOn` | Scrollbar mode | Scrollbar visibility. |
| `Show Word Count` | boolean | `false` | `true`, `false` | Show word count. |
| `Text Drag And Drop` | boolean | `true` | `true`, `false` | Allow dragging selected text. |
| `Smart Copy Cut` | boolean | `true` | `true`, `false` | Copy or cut the line when nothing is selected. |
| `User Sets Of Chars To Enclose Selection` | string list | (empty) | Character sets | User-defined enclosing sets. |
| `Vi Input Mode Steal Keys` | boolean | `false` | `true`, `false` | Vi mode takes over key shortcuts. |
| `Vi Relative Line Numbers` | boolean | `false` | `true`, `false` | Relative line numbers in Vi mode. |
| `Word Completion` | boolean | `true` | `true`, `false` | Complete words from the document. |
| `Word Completion Minimal Word Length` | integer | `3` | Positive integer | Minimum word length for completion. |
| `Word Completion Remove Tail` | boolean | `true` | `true`, `false` | Remove the word tail on completion. |
| `Show Documentation With Completion` | boolean | `true` | `true`, `false` | Show docs next to completions. |
| `Multiple Cursor Modifier` | integer | `Qt::AltModifier` | Qt keyboard modifier | Modifier for multiple cursors. |
| `Show Folding Icons On Hover Only` | boolean | `true` | `true`, `false` | Show fold icons only on hover. |
| `Show Statusbar Line Column` | boolean | `true` | `true`, `false` | Show line and column in the status bar. |
| `Show Statusbar Dictionary` | boolean | `true` | `true`, `false` | Show the dictionary in the status bar. |
| `Show Statusbar Input Mode` | boolean | `true` | `true`, `false` | Show the input mode in the status bar. |
| `Show Statusbar Highlighting Mode` | boolean | `true` | `true`, `false` | Show the highlighting mode in the status bar. |
| `Show Statusbar Tab Settings` | boolean | `true` | `true`, `false` | Show tab settings in the status bar. |
| `Show File Encoding` | boolean | `true` | `true`, `false` | Show the file encoding in the status bar. |
| `Statusbar Line Column Compact Mode` | boolean | `true` | `true`, `false` | Compact line and column display. |
| `Show Line Ending Type in Statusbar` | boolean | `false` | `true`, `false` | Show the line ending type in the status bar. |
| `Enable Accessibility` | boolean | `true` | `true`, `false` | Enable accessibility support. |
| `Cycle Through Bookmarks` | boolean | `true` | `true`, `false` | Wrap around when jumping between bookmarks. |
| `Disable current line highlight if inactive` | boolean | `false` | `true`, `false` | Drop current-line highlight when unfocused. |
| `Hide cursor if inactive` | boolean | `false` | `true`, `false` | Hide the cursor when unfocused. |
| `Disable bracket match highlight if inactive` | boolean | `false` | `true`, `false` | Drop bracket highlight when unfocused. |

## `[KTextEditor Renderer]`

| Key | Type | Default | Possible values | Description |
|---|---|---|---|---|
| `Auto Color Theme Selection` | boolean | `true` | `true`, `false` | Pick the color theme automatically. |

## Notes

- Integer "Possible values" show the kind of value, since the source gives enum names only for some defaults. I did not verify what each number means.
- The `ScrollPastEnd` option appears under the key string `Scroll Bar Mini Map Width` in the source (likely an upstream copy-paste slip), so its real key name is uncertain and I left it out.
- Not found in the sources I checked, so omitted: `Config Revision`, `Maximal Open Recent Files`, `Show Symbol`, `Show Whole Bracket Expression`, `Show Indentation Lines`, `Animate Bracket Matching`, `Color Theme`, `Line Height Multiplier`, `Text Font`, `Word Wrap Marker`, `Shoebox`, and others from the original list. `Open New Tab In Front Of Current` is listed under its source name, `Open New Tab To The Right Of Current`.

## Sources

- https://raw.githubusercontent.com/KDE/kate/master/apps/lib/katemainwindow.cpp
- https://raw.githubusercontent.com/KDE/kate/master/apps/lib/kateconfigdialog.cpp
- https://raw.githubusercontent.com/KDE/ktexteditor/master/src/utils/kateconfig.cpp

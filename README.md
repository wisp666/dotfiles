# dotfiles

This repository holds personal dotfiles for Linux desktop and server machines.
The `bash/` directory contains **BashBase**, a small modular Bash configuration framework.

## BashBase structure

```text
bash/
├── .bashbase
├── scripts/
│   ├── colours.sh
│   ├── ls-colours.sh
│   ├── prompt.sh
│   ├── git.sh
│   ├── history.sh
│   ├── aliases.sh
│   └── functions.sh
├── install.sh
├── README.md
└── .gitignore
```

Only interactive shells source `.bashbase`. `~/.bashbase.local` is sourced before the modules so
theme and colour overrides are available during initialization. The modules are loaded in this order:
colours, ls colours, prompt, Git, history, aliases, and functions.

- `colours.sh`: centralizes ANSI and true-colour definitions.
- `ls-colours.sh`: builds `LS_COLORS` and `GREP_COLORS` from the centralized palette.
- `prompt.sh`: builds the two-line Unicode prompt, command execution timestamp, Git and virtual-environment sections.
- `git.sh`: reads local Git state from `git status --porcelain=v1 --branch`.
- `history.sh`: configures timestamped, append-only history.
- `aliases.sh`: enables colour output for common commands.
- `functions.sh`: provides sourced shell utilities such as `histgrep`.

## Installation

From the repository:

```bash
bash bash/install.sh
```

The installer creates `~/.bashbase` as a symlink, backs up `~/.bashrc`, and adds a marked BashBase block.
It does not require sudo and is idempotent.

Preview changes first:

```bash
bash bash/install.sh --dry-run
```

Remove only BashBase-managed changes:

```bash
bash bash/install.sh --uninstall
```

## Manual installation

Create the link and source it from `~/.bashrc`:

```bash
ln -s /absolute/path/to/dotfiles/bash/.bashbase ~/.bashbase
echo 'source ~/.bashbase' >> ~/.bashrc
```

Back up `~/.bashrc` first if its contents are important.

## Example prompt

```text
╭─ user@hostname ~/projects/dotfiles [main !?]
╰─$ git status
2026-11-28 16:32:01
```

The first line shows user and host, working directory, Git state, and active Python virtual environment.
The second line shows `$` or `#` for root. After a command is submitted, its timestamp appears before
the command output. There are no dynamically sized separator characters to wrap.

## Colour palette

| Component | Colour |
|---|---|
| Username and hostname | `#6EE787` |
| Current directory | `#79B8FF` |
| Git branch | `#D2A8FF` |
| Git status indicators | `#FFA657` |
| Date and time | `#E3B341` |
| Separator | `#555555` |
| Command input | `#A5D6FF` |
| Normal output | Terminal default |
| Root prompt | `#FF7B72` |
| Errors | `#FF7B72` |
| Success | `#6EE787` |
| Warnings | `#FFA657` |
| Python virtual environment | `#56D4DD` |

The default theme preserves the palette above. The `accessible` theme uses a blue/orange palette with
bold and underline distinctions designed to remain distinguishable for common colour vision deficiencies.
Choose `high-contrast` for vivid colours on black backgrounds. To select a theme for future shells,
set `BASHBASE_THEME` in `~/.bashbase.local`; in a running shell use `bashbase_theme_set THEME`.
List available themes with `bashbase_theme_list`.

Individual colours override any theme. For example, set these in `~/.bashbase.local`:

```bash
BASHBASE_THEME=accessible
BASHBASE_COLOUR_OVERRIDE_DIRECTORY='#00FFAA'
```

Supported colour capability modes are `auto` (the default), `truecolor`, `256`, `16`, and `none`.
Set `BASHBASE_COLOUR_MODE` to a mode to override detection, which is useful in SSH sessions where
`COLORTERM` may be absent. Automatic detection checks `COLORTERM`, then `TERM` (including 256-colour
terms); it does not change terminal emulator settings.

The shared converter validates `#RRGGBB` values and generates raw ANSI sequences, Bash prompt-wrapped
sequences, and ANSI parameter strings for `LS_COLORS` and `GREP_COLORS`. `ls-colours.sh` distinguishes
directories, links, executables, devices, special permissions, archives, images, videos, and audio files
without coloured backgrounds; bold and underline provide additional cues. `none` disables colour and
emphasis formatting.

## Git indicators

| Indicator | Meaning |
|---|---|
| `!` | Modified files |
| `?` | Untracked files |
| `+` | Newly staged files |
| `x` | Deleted files |
| `>` | Renamed files |
| `*` | Local branch ahead of upstream |
| `v` | Local branch behind upstream |
| `~` | Merge conflicts |

Example: `[main !?+]`. BashBase never fetches, pushes, commits, or changes repository contents.

## History and histgrep

History retains 20,000 entries in memory and up to 50,000 in the history file. Entries are timestamped
with `YYYY-MM-DD HH:MM:SS`, appended after commands, and shared between sessions more safely through
`history -a`/`histappend`. Existing `HISTCONTROL` and `HISTIGNORE` settings are not changed.
Previously recorded entries cannot gain timestamps retroactively.

```bash
histgrep rsync
histgrep "docker compose"
histgrep "ssh homeserver"
histgrep -pattern
```

The argument is a regular expression. Text beginning with `-` is passed after `grep --`.

## Reload and local overrides

Reload interactive configuration with:

```bash
bashbase_reload
```

Machine-specific settings can be placed in `~/.bashbase.local`:

```bash
BASHBASE_THEME=accessible
BASHBASE_COLOUR_OVERRIDE_DIRECTORY='#00FF00'
```

This file is sourced before the modules are loaded and again by `bashbase_reload`.

## Adding modules

Add a sourced file under `bash/scripts/`, then add its filename to `bashbase_load_modules` in `.bashbase`.
Add module guards and prefix internal functions and variables with `bashbase_` or `BASHBASE_`.

## Bash prompt implementation

`PS1` is the prompt shown before a command. `PS0` is emitted after the command is read and before it runs;
BashBase uses it to display the timestamp and reset text colour so command output keeps its normal colours.
`PROMPT_COMMAND` is a hook run before each prompt; BashBase preserves existing string or array hooks.
Empty submissions do not execute a command and therefore do not trigger `PS0`.

ANSI sequences must be wrapped as `\[` and `\]` in `PS1`. These markers tell Bash that enclosed bytes
occupy no terminal columns. The fixed Unicode prompt does not calculate separator widths, so it remains
stable when the terminal is resized.

Typing sudo commands in red would require a Readline key binding or complicated input highlighting.
Native Bash does not provide reliable command-line syntax highlighting, so this is currently a documented
future enhancement.

## Git configuration

BashBase does not overwrite global Git configuration. To enable Git colour output manually:

```bash
git config --global color.ui auto
```

## Known limitations

- Automatic colour capability detection relies on `COLORTERM` and `TERM`; use `BASHBASE_COLOUR_MODE`
  when the detected terminal capability is inaccurate.
- Red sudo-command typing is not implemented.
- Narrow terminals may omit Git or virtual-environment details and keep a safe timestamp.
- Timestamps exist for history entries recorded after BashBase is enabled.
- Multiple shells can append history but Bash does not merge entries into the in-memory list automatically.
- `histgrep` searches the current session's history, not every shell at the same moment.

## Troubleshooting

Validate syntax:

```bash
bash -n bash/.bashbase bash/scripts/*.sh bash/install.sh
```

Use a temporary HOME when testing installation:

```bash
tmp_home=$(mktemp -d)
HOME="$tmp_home" bash bash/install.sh --dry-run
HOME="$tmp_home" bash bash/install.sh
HOME="$tmp_home" bash bash/install.sh --uninstall
```

If a prompt displays literal colour sequences, confirm that `PS1` uses prompt-wrapped sequences from
`colours.sh`. If Git state is stale, open a new prompt; BashBase reads Git only when rendering a prompt.

## References

- [GNU Bash manual](https://www.gnu.org/software/bash/manual/bash.html)
- [Bash PROMPTING](https://www.gnu.org/software/bash/manual/bash.html#index-PROMPTING)
- [Bash GNU Readline](https://tiswww.case.edu/php/chet/readline/rltop.html)
- [Git status documentation](https://git-scm.com/docs/git-status)
- [Git configuration](https://git-scm.com/docs/git-config)

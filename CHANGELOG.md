# Changelog

All notable changes to this project are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.3.1] - 2026-12-31

_tracks tag `v0.3.1`_

### Added

- Rex backend, used when `REX_BLOCK` is set and `HC_TERMINAL_ID` is not.
- `new_agents` entries can use `herdr_do` to start an agent through a herdr-app mod, such as a launcher that asks for model and effort. Neovim does not attach to agents started this way.
- `save_before_send` option to save a modified buffer before `send` or `send_selection`, so the agent reads your latest edits. It is off by default.
- Notification with the agent's reply when a turn finishes, controlled by `notify_on_done` (on by default). Reply text is available for local Claude Code agents; other agents show "done".
- Reply notifications render as Markdown, with wrapping that keeps code, tables and CJK text intact.
- `notify` option to customize reply notifications.
- Reply notifications show the full reply, stay until your first key or mouse action outside them, then close after `notify_linger_ms` (default 3 seconds).
- Reply notification countdowns pause while the picker or compose window is open, and notifications have a clickable `[X]` close button.
- `notify_max` (default 3) limits open reply notifications, and `notify_max_age_ms` (default 8 minutes) closes forgotten ones unless focused.
- The compose window title shows the agent's model.
- Styled title and footer labels on compose and attach windows, and a `winblend` option (default 8) for pseudo-transparency.
- `statusline` support through `status()` and `status_hl()`, for showing agent state in lualine.
- One key, set by `toggle_key` (replaces `zoom_key`), controls the attach window: press once to hide or show it without losing the session, or twice quickly to zoom.

### Changed

- The compose window now opens at the bottom left.
- Sending a message now closes all open reply notifications and no longer shows a "Sent to" message. Failures still warn.

### Fixed

- Improved sending to Rex: restored sending on Rex 1.0.1, and multi-line messages that start with a slash command now run it on Claude Code. Tabs are dropped and very long messages can still collapse; Codex is untested.
- Added a short delay before Enter on Rex sends, to address messages sometimes staying unsent in the agent's input. The original failure could not be reproduced, so this fix is unverified.
- Older queued reply notifications no longer reappear one by one as you close them, and the `[X]` button now shows with other notification render styles.
- The lualine status text now updates immediately when agent status changes.
- Deferred opening from the picker until after it closes, avoiding a race with the closing window.

## [0.3.0] - 2026-11-07

_tracks tag `v0.3.0`_

### Added
- The picker offers "New <agent>" rows when your Neovim space has no agent running, starting the chosen agent in a login shell and opening its terminal; configure the list with `new_agents`.
- `attach()` lets you pick an agent and operate it in a floating terminal; closing the window detaches while the agent keeps running, and `zoom_key` toggles full width.
- A `close_key` option (default `<C-q>`) cancels the compose window from normal and insert mode, and the window is now a 4:3 landscape up to 80 columns that wraps without splitting words.

### Changed
- Neovim 0.11 or newer is now required, because the attach terminal depends on it.
- `q` in normal mode no longer cancels the compose window; press `close_key` (default `<C-q>`) instead.

## [0.2.1] - 2026-11-06

_tracks tag `v0.2.1`_

### Added
- A selection within a single line now sends a bare `@path` file reference instead of one with a line range, so you can reference just the file from a line you are on.

### Fixed
- Sending from visual mode no longer drops the compose window into normal mode when the lone-agent picker skip opens it immediately.

## [0.2.0] - 2026-11-06

_tracks tag `v0.2.0`_

### Added
- `send_key` now accepts a single key or a list, and Cmd-Return (`<D-CR>`) sends the message on macOS alongside the existing `<C-s>`.
- The picker is skipped when the current space holds exactly one agent, and a new `back_key` (default `<BS>`) returns from the message window to the picker with your draft kept.

## [0.1.1] - 2026-11-06

_tracks tag `v0.1.1`_

### Fixed
- The agent preview window no longer wraps long lines or shows an empty gutter on the left, so the terminal snapshot renders like the agent's own pane.

## [0.1.0] - 2026-11-06

_tracks tag `v0.1.0`_

### Added
- Send a file or line-range reference plus a message from a floating buffer to a coding agent in herdr-app, picking the target from a snacks.nvim picker with one tab per space across local and remote machines.
- Documented requirements, installation, usage and options in a new README, and released the plugin under the MIT license.
- Added a `split_machines` option (off by default) that gives remote spaces their own `space@machine` tab.

### Fixed
- Tab names with CJK or accented characters are no longer mangled, since only Nerd Font icon codepoints are stripped, and the raw agent name is kept instead of a shortened claude-code.
- Model labels are no longer misdetected from values like `X=--model foo`, and remote agents now get absolute paths while only local agents in the current space get cwd-relative ones.

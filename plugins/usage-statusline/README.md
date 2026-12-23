# usage-statusline

A Claude Code status line for Windows:

```
Opus | ctx 42% | 5h █████░│░░░ 50% ↻ 6:40pm | 7d ██░░░░░░░│ 20% ↻ Dec 24 5am
C:\code\app | ⎇ main
```

- the model
- how much of the context window is used
- 5-hour and 7-day rate limit usage as bars (green, yellow from 50%, red from 80%) with the local time each one resets
- a thin white `│` marker drawn on top of each bar showing how far you are through that window (every cell of the bar has a background colour, dark grey behind the dotted unused part, so the marker sits on the bar without a gap): a fill ahead of the marker means you are using the limit faster than it refills
- the current folder and git branch, on a second line

Rate limit bars appear only on a Claude subscription, once Claude Code has rate limit figures for the session.

## Install

At the prompt of a Claude Code terminal session:

```
/plugin marketplace add rukon023/claude-code-plugins
/plugin install usage-statusline@rukon-plugins
```

Pick a scope when prompted. The status line turns on at the next start of Claude Code if you have no other status line configured.

If you already have a status line, replace it with this one by running:

```
/usage-statusline:setup
```

## How it works

At each start, the plugin copies its script to its data folder (`~/.claude/plugins/data/usage-statusline-<marketplace>/`), a path that stays the same across plugin updates, and `statusLine` in `~/.claude/settings.json` points there. It changes only the `statusLine` entry and leaves the rest of the file exactly as it was. Before changing `settings.json` it saves a copy as `settings.json.bak-<date>-<time>` (the five most recent copies are kept). If `settings.json` has comments or a syntax error, or the edit cannot be checked, the file is left alone and you are shown the entry to add by hand.

`/usage-statusline:setup` only runs when you type it; Claude does not run it on its own.

The script also saves the latest rate limit figures to `~/.claude/usage-cache.json`, so other hooks can read them.

## Uninstall

Uninstalling the plugin does not remove the `statusLine` entry from `~/.claude/settings.json`; delete it there (or run `/statusline` to set a different one).

## License

MIT

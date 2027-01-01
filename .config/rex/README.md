# Rex

[Rex](https://www.superlogical.com/rex) is a terminal and multiplexer from the
makers of Ghostty. Sessions live in a server on each machine, so they survive a
closed window and open from another Mac or an iPhone. It says which agents are
working, waiting or done.

`init.lua` gives it Ghostty's keys and look, so both terminals feel the same.

## Install

There is no Homebrew cask. Download the app from
[superlogical.com/rex/download](https://www.superlogical.com/rex/download), then:

```bash
make link
ln -s "/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex" ~/.local/bin/rex
rex config reload
rex skill setup      # teaches Claude Code, Codex and OpenCode to use Rex
```

In Rex press `Cmd+Shift+P` and run **Apply Field Notebook Look**. The app keeps
its theme and font itself, so run it once per Mac and again after a palette
change. The theme is the one rendered for Ghostty
(`.config/ghostty/themes/field-notebook`); no colour is written here.

## Keys

The same as [Ghostty](../ghostty/README.md):

| Key | Action |
| --- | --- |
| `Cmd+D`, `Cmd+Shift+D` | Split right, down |
| `Cmd+H/J/K/L` | Move between panes |
| `Cmd+Ctrl+H/J/K/L` | Resize the pane |
| `Cmd+Enter` | Zoom the pane |
| `Cmd+Shift+E` | Equal panes |
| `Cmd+Shift+Left/Right` | Previous, next tab |
| `Cmd+Up/Down` | Scroll a page |
| `Cmd+F` | Full screen |

Only in Rex:

| Key | Action |
| --- | --- |
| `Cmd+O` | Open a project: Claude Code on the left, a shell on the right. Goes to its session if there is one |
| `Cmd+Shift+A` | Claude Code beside this pane, in its directory |
| `Cmd+Shift+X` | Codex beside this pane |
| `Cmd+Shift+L` | lazygit beside this pane |
| `Cmd+S` | Change session (Rex's `Cmd+K`) |
| `Cmd+Shift+F` | Find (Rex's `Cmd+F`) |
| `Cmd+Shift+Up/Down` | Previous, next prompt (Rex's `Cmd+Up/Down`) |

## Other machines

Add hosts in the app, not here: real hosts stay out of this repository.

## Check

```bash
rex config check     # reads the file without loading it
rex keymap           # what each key does, and the line that says so
```

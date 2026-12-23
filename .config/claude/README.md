# Claude Code

Claude Code keeps its own state in `~/.claude/`, and almost none of it is
tracked here. The CLI is installed by its own installer into
`~/.local/bin/claude` (`.zshrc` puts that on `PATH`), and `aliases.zsh` defines
`cc='claude'`. Per-repo instructions go in that repo's `CLAUDE.md`; this
repo's is at the root.

## Themes

`themes/` holds custom Claude Code themes:

| File | Base | Matches |
| --- | --- | --- |
| `lscaturchio.json` | `dark` | lscaturchio.xyz, dark mode |
| `lscaturchio-light.json` | `light` | lscaturchio.xyz, light mode |

Stow links this directory to `~/.config/claude/`, which Claude Code never
opens: it reads custom themes from `~/.claude/themes/` (or
`$CLAUDE_CONFIG_DIR/themes/`). Put them there with:

```bash
make claude-themes            # or: bin/claude-themes install
bin/claude-themes status      # where they landed
```

On Windows, `windows\setup.ps1 -Apply` copies them instead. See
[bin/claude-themes](../../bin/claude-themes) for the full interface.

Then pick one with `/theme` in Claude Code; that stores
`"theme": "custom:lscaturchio"` in Claude Code's own `settings.json`, which is
not tracked. If `~/.claude/themes/` did not exist when Claude Code started,
restart it once.

A theme sets Claude Code's own colours only. The terminal background and font
come from the terminal.

### Colours

Both follow lscaturchio.xyz (accent `#6fce9a` on `#111614` in the dark one).
The dark file is rendered from the
[Field Notebook palette](../palette/README.md) by `bin/rice-themes render`;
the light one is edited by hand. The site defines no warning, plan-mode or diff colours, so those
tokens are chosen to sit beside its green. Each file has three fields —
`name`, `base`, and `overrides` (a map of colour token to `#rrggbb`); a token
left out falls through to the base preset.

## Plugins and MCP servers

`~/.claude.json` (user-scope MCP servers) and `~/.claude/plugins/` hold OAuth
tokens and session state next to the configuration, so they are not tracked
either. [bin/claude-sync](../../bin/claude-sync) holds the list instead and
adds what is missing through the `claude` CLI, dry run by default:

```bash
make claude-sync               # what would be added
make claude-sync apply=1       # add it
```

Hooks get the same treatment. `~/.claude/settings.json` is not tracked, so
[hooks.json](hooks.json) holds the value of its `hooks` key and `claude-sync`
merges in any command missing under its event and matcher, leaving every
other hook and setting alone. Two hooks are there:

- A raw `gh pr merge` in an agent's Bash tool is denied, and the reason names
  [bin/gh-merge-green](../../bin/gh-merge-green) instead.
- The pace gate denies the Agent and Workflow tools while weekly subscription
  usage is at 80% or more, or more than 15 points ahead of the share of the
  week that has passed. It reads the last reading the orchestrator's fleet
  runner recorded in `$FLEET_STATE/claude-usage.json` (default
  `~/.local/state/fleet`), so it is only as fresh as the last scheduled Claude
  run, and it does nothing on a machine without that file or once the window
  has reset. A call with `model: "haiku"` passes, and `CLAUDE_PACE_GATE=off`
  in Claude's environment lifts it.

The github plugin authenticates with `$GITHUB_PERSONAL_ACCESS_TOKEN`, exported
by `.zshrc` from `gh auth token`; run `gh auth login` once per machine.

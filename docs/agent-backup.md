# When Claude's limit is reached

Two parts. `claude-backup` works on any device with Claude Code. The Linux box
adds a model of its own, which every device can use while the box is on.

## On any Mac or Linux machine

`claude-backup` is Claude Code with another model behind it: the same program,
project and rules. Plain `claude` stays on the Claude plan. It takes the first
model that answers:

| | Model | Needs | Cost |
| --- | --- | --- | --- |
| 1 | Muse Glimmer on this computer | the model here (the Linux box) | none |
| 2 | Muse Glimmer on the Linux box | the box on, Tailscale on both | none |
| 3 | GLM 5.3 online, at OpenRouter | an OpenRouter account and key | none for 50 requests a day |

Set it up once on each device:

1. Install it: `make agent-backup apply=1` in this repo. It needs nothing else
   from the repo, so on a device without a checkout copy `bin/claude-backup`
   into `~/.local/bin`.
2. Make an account and a key at <https://openrouter.ai/keys>. Give the key a
   credit limit.
3. Run `claude-backup --key` and paste the key. It is saved in
   `~/.config/claude-backup/key`, readable by you only, and never in a repo.
4. When the box is on, run `claude-backup --box NAME` with its Tailscale name.
5. Run `claude-backup --check`.

Then use it: `cd ~/code/some-project && claude-backup`.

Things to know:

- **Requests:** one job can take 20 or more, so 50 a day is a few small jobs.
  After $10 of credit is bought, once, the free models allow 1,000 a day.
- **Free can end.** OpenRouter can withdraw a free model. Then `--check` says so,
  and `BACKUP_MODEL=<name> claude-backup` picks another. Names without `:free`
  cost money.
- **Private code:** the online model reads what Claude Code sends it, and a
  free one may keep it. Keep client code on 1 and 2.
- **It always asks first,** whatever your usual permission mode is.

## On a phone

A phone cannot run Claude Code. With a computer on, use T3 Code or a terminal
app over Tailscale and run `claude-backup` on that computer. With no computer
on, <https://openrouter.ai/chat> answers questions with the same account, but it
cannot change your projects.

## On the Linux box

The box can keep working on an open model that runs on its own GPU:
Muse Glimmer 1.5, 30B (Meta, Apache 2.0), served by Ollama on
`127.0.0.1:11435`. One command installs and checks all of it. It is safe to
run again, and without `apply=1` it changes nothing:

```bash
cd ~/code/dotfiles && make agent-backup apply=1
```

It ends with **Still to do**, the steps only you can take, and exits 1 while
there are any.

## What it sets up

| Piece | What it is for | Where it is configured |
| --- | --- | --- |
| Muse Glimmer | the model behind everything below | homelab, `host/agents.sh` |
| Pi, as `pi-box` | coding by hand in a terminal | `agents/pi/`, `bin/pi-box` |
| T3 Code | the same agents from a browser or the phone | installed only; its settings are its own |
| Hermes Agent | an assistant with memory | `bin/hermes-offline`, [hermes.md](hermes.md) |
| tmux | a session that outlives a dropped connection | `.config/tmux/` |
| Tailscale | reaching the box from outside, with no open port | homelab, `host/agents.sh` |
| Claude Remote Control | Claude itself from the phone, back after a reboot | homelab, `host/claude-remote-control.service` |
| The software factory | its jobs move to the model and back | orchestrator, `scripts/linux/backup.py` |

## Your steps, once

1. Check for space with `df -h ~`. If the model is already here
   (`curl -s http://127.0.0.1:11435/api/tags` names it), 3 GB is plenty. If
   not, it is a 19 GB download and the installer wants 24 GB free.
2. Run the command above. It asks for your password for Tailscale.
3. Sign in to Tailscale: `sudo tailscale up`, then open the link it prints.
   Install Tailscale on the phone and sign in to the same account.
4. Let Claude Remote Control start on its own: `cd ~/code && claude
   remote-control`, answer its two questions (trust this folder, turn on
   remote control), then stop it with Ctrl+C.
5. Run the command again. It should end without **Still to do**.
6. Start T3 Code: `t3 up`. Pair the phone with `t3 pair --tailscale`. For that,
   turn on MagicDNS and HTTPS certificates in Tailscale's admin page, under
   DNS, and run `sudo tailscale set --operator=$USER` once.

## Using it

- **Pi:** `cd ~/code/some-project && pi-box`. Pi runs what the model writes
  without asking, so it works in a container that sees that folder only: no
  home directory, SSH keys, GitHub login or other local services, and git's
  hooks and settings are read-only. It can commit; you push. Read what it
  wrote before you run it outside. That includes running git in a repository
  it made itself, such as a new subfolder with its own `.git`.
- **T3 Code:** it starts Pi as `pi`, which here is `pi-box` too. If T3 Code
  does not find it, set Pi's path to `~/.local/bin/pi` in its settings.
- **Hermes:** `hermes`.
- **tmux:** `tmux new -A -s work` starts or rejoins the same session from any
  device.

## The factory's switch

It is off until you turn it on. Run these in
`~/code/_orchestrator-automation`:

```bash
.venv/bin/python scripts/linux/backup.py try      # one small repair on the real model
.venv/bin/python scripts/linux/backup.py auto     # take over at Claude's limit, go back at the reset
.venv/bin/python scripts/linux/backup.py always   # run those jobs on the model all the time
.venv/bin/python scripts/linux/backup.py off      # Claude only
```

Turn it on only after `try` says ok. The rules are the same as for Claude:
tests must pass, every change is a pull request, and Claude still reviews it
before it can merge, so pull requests may wait for the reset.

## What to expect of the model

- Good for: small fixes with a clear error, missing tests, docs, chores,
  questions about code it can read.
- Not good for: design, changes across many files, anything it must know
  without looking it up. Artificial Analysis
  [scores it 31](https://artificialanalysis.ai/articles/meta-muse-glimmer-1-5),
  against 65 for Claude's strongest Opus.
- One thing at a time: the GPU holds one large model, so a factory job, Pi and
  Hermes take turns, and a game will fight all three.

For harder work without Claude, use `claude-backup --online`.

## Checking it

```bash
make agent-backup                                   # what is missing
systemctl --user status ollama-muse                 # the model's server
curl -s http://127.0.0.1:11435/api/ps               # what is on the GPU now
```

# Security

## What to report

These are dotfiles, but some of them run code as your user:

- `install.sh` copies files into `$HOME` and edits `config.toml`.
- `.local/bin/cli-deck` and `plugins/walls/thumbs.sh` run shell commands.
- The Noctalia plugins in `.local/share/noctalia/plugins/` are Luau scripts. Noctalia runs plugins with your user's full rights, without a sandbox.

Report anything in these files that could run commands you did not ask for, read or write files outside the ones it is meant to touch, or leak data: for example a file name, wallpaper name or window title that ends up executed by a shell.

Bugs in Noctalia, niri or other upstream software belong in their own projects.

## How to report

Use [private vulnerability reporting](https://github.com/Rakhulsr/clean/security/advisories/new) on this repository. Please do not open a public issue for a security problem.

Include the file, what an attacker controls, and the steps to reproduce. This is a personal project, so replies come when I have time, usually within a week.

## Supported versions

Only the latest commit on `main`.

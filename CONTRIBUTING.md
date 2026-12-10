# Contributing

Fixes, ports to other screens and new ideas are welcome. `main` is protected: every change goes through a pull request and needs one approving review before it can be merged.

## Before you start

- For a bug, open an issue first with your Noctalia version (`noctalia --version`), your niri version (`niri --version`) and what you saw. A screenshot helps for anything visual.
- For a bigger change (a new plugin, a different bar layout), open an issue to talk it over before you write it. A rice is a matter of taste, so not every good idea fits this one.
- Security problems go through private reporting, not issues. See [SECURITY.md](SECURITY.md).

## Opening a pull request

1. Fork the repository and create a branch from `main`, for example `fix/lock-gauge-temp`.
2. Make your change. Keep one topic per pull request.
3. Check it on your own setup:

   ```sh
   niri validate -c .config/niri/config.kdl
   noctalia config validate .config/noctalia/config.toml
   noctalia plugins lint .local/share/noctalia/plugins/*
   ```

4. Commit with a short message in the style the history already uses: `type(scope): what changed`, such as `fix(lock): gauge shows -- without a GPU sensor` or `feat(bar): ...`. Types in use: `feat`, `fix`, `docs`, `chore`, `revert`.
5. Push to your fork and open a pull request against `main`. Say what the change does and why, and add a before/after screenshot for anything you can see.

Review comments have to be resolved before merging. A new push after an approval needs a fresh review.

## Rules of the repo

- **Paths.** The tree mirrors `$HOME`. Never commit your own home path or user name: write `@HOME@` and `@USER@` in `config.toml`, and `install.sh` fills them in.
- **Noctalia v5 only.** The shell config is Noctalia v5's TOML format. Do not add files for the old Quickshell-based Noctalia.
- **Plugins.** Follow the layout of the existing ones in `.local/share/noctalia/plugins/`: a `plugin.toml` with `plugin_api`, a Luau entry per surface, and English strings in `translations/en.json`. Raise `plugin_api` only when you use a newer API, and say so in the pull request.
- **Keybinds.** A bind that should appear in the shortcut sheet needs a `hotkey-overlay-title`. Keep the banner comments in `70-binds.kdl`: the sheet reads them as section names.
- **Screenshots.** Put new ones in `docs/screenshots/` as `.webp`, 1920 px wide or less.
- **Comments.** Say why something is done when the code cannot show it. Do not describe what a line plainly does.

## License

By contributing, you agree that your work is released under the [MIT License](LICENSE).

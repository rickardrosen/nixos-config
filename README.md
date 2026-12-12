# nixos-config

## Framework developer tools

Framework installs devenv from `cachix/devenv`. It follows upstream's default
branch, including development commits, with the exact revision pinned in
`flake.lock`. To update devenv, review the lockfile change before rebuilding.

```sh
nix flake update devenv
git diff -- flake.lock
sudo nixos-rebuild switch --flake .#framework
```

Automatic system upgrades are disabled on Framework. Rebuilding without updating
the lockfile keeps the pinned devenv version.

Claude Code uses [Anthropic's native installer](https://code.claude.com/docs/en/setup)
under the user account. Run this as `rickard` to install on the stable channel.

```sh
curl -fsSL https://claude.ai/install.sh | bash -s stable
claude doctor
```

The installer puts its launcher in `~/.local/bin` and Claude Code updates in the
background independently of NixOS rebuilds. Framework enables `nix-ld` for the
upstream Linux binary.

The old `pkgs/claude-code.nix` and `scripts/update-claude-code.sh` are no longer used
by Framework. They are retained to preserve the pending work on those files.

Generated `.devenv/` and `.direnv/` directories are ignored at every depth. The
root and `machines/` ad-hoc `devenv.lock` files are also ignored because neither
directory defines a devenv project. If adding one, remove its specific ignore
rule and commit its lockfile. Keep the system `flake.lock` tracked.

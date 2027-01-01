# CLAUDE.md — dotfiles-NetBSD

Project memory for Claude Code, auto-loaded every session. The rules every dotgibson repo
shares are vendored from Core and pulled in here:

@core/CLAUDE.fleet.md

This file says only what is true of this repo.

## What this repo is

The **OS-native layer for NetBSD**, community tier, terminal only. Packages come from `pkgin`, the binary side of pkgsrc.

## The rules that bite

- **`pkgin` takes its options before the verb** (`pkgin -y install`), and `up` adds its own at the
  end, so upgrades go through `scripts/netbsd-pkg.sh`.
- **Package names lie.** `fd` is a file manager (`fd-find` is the tool), `delta` is a tool from
  2006 (`git-delta` is the pager).
- **`/usr/pkg/bin` is last on NetBSD's own PATH.** `zsh/zshenv.zsh` puts it first, for the newer
  tmux.
- **`bin/tmux` comes before even that.** It turns kqueue off, or tmux commands sometimes hang.
  Cron never reads the zsh files, but its entry copies this PATH.
- **The base has BSD tools**: no `nproc`, `sha256sum` or `stat -c`, no `ip`.
- Linux runners test only the links. `test/full-install.sh` in `netbsd.yml` is the real test.

## Where things are

- `bootstrap.sh`, `install/packages.txt`, `os/`, `zsh/`: as in every OS repo
- `bin/tmux`: the tmux wrapper, used in place and not linked
- `scripts/netbsd-pkg.sh`: what one plain command cannot say, and the base reminder
- `test/`: `check-links.sh`, `check-packages.sh`, and `full-install*.sh` (throwaway VMs only)
- `core/`: vendored Core (read-only here)

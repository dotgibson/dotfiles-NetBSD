# Changelog

All notable changes to **dotfiles-NetBSD** are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

This covers the NetBSD layer only. The version of Core it carries is in
[`core.lock`](core.lock), and changes to Core are in dotfiles-core's own changelog.

## [Unreleased]

### Added

- **The NetBSD layer, terminal only.** `./bootstrap.sh` installs the tools pkgsrc has ready
  made, links the shared configuration and makes zsh the login shell, on NetBSD 11.1.
- **`up` updates packages and never the base system.** It ends with which release is running;
  `base-check` shows it.

### Fixed

- **tmux no longer hangs now and then when a command starts it** (`bin/tmux`). A command could
  wait for good on an answer that had already come, which stopped the daily job's plugin update
  for ten minutes. On NetBSD tmux now runs without kqueue, as it already does on FreeBSD.

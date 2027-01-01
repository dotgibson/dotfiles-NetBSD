<!-- Back to top link -->
<a id="readme-top"></a>

<!-- Project Shields -->
<div align="center"><nobr>

[![dotgibson][dotgibson-shield]][dotgibson-url]<!--
-->[![CI][ci-shield]][ci-url]<!--
-->![Last Commit][lastcommit-shield]<!--
-->[![Contributors][contributors-shield]][contributors-url]<!--
-->[![Forks][forks-shield]][forks-url]<!--
-->[![Stargazers][stars-shield]][stars-url]<!--
-->[![Issues][issues-shield]][issues-url]<!--
-->[![MIT License][license-shield]][license-url]

</nobr></div>

# dotfiles-NetBSD

The NetBSD layer of [dotgibson](https://github.com/dotgibson): the same zsh, tmux, Neovim,
prompt and shortcuts as every other machine, installed from pkgsrc's ready-made packages.

> **Community-maintained.** It gets every shared update and is tested on each change, but it is
> not used daily by the author. It is the terminal only: there is no desktop here yet.

Tested on NetBSD 11.1, on Intel and AMD (amd64). ARM is untested.

## Getting Started

NetBSD starts without `bash`, `git`, `sudo` or `pkgin`, the package installer. As root, with your
own user name in place of `you`:

```sh
export PKG_PATH="https://cdn.NetBSD.org/pub/pkgsrc/packages/NetBSD/$(uname -p)/$(uname -r)/All"
pkg_add pkgin
pkgin -y update
pkgin -y install bash git sudo
echo '%wheel ALL=(ALL:ALL) ALL' > /usr/pkg/etc/sudoers.d/wheel
usermod -G wheel you
```

If the installer already offered you `pkgin` and you took it, skip the first two lines.

Log out and back in as yourself, then:

```sh
git clone https://github.com/dotgibson/dotfiles-NetBSD ~/dotfiles-NetBSD
cd ~/dotfiles-NetBSD
./bootstrap.sh
```

It installs the packages, links the configuration and makes zsh your login shell. Open a new
terminal, then run `core-doctor` to check it. It is safe to run again. `--dry-run` shows
everything it would do and changes nothing; `--links-only` skips the packages.

## Updating

`up` updates your **packages** and never the NetBSD base system. It ends by saying which release
is running and where the upgrade guide is. `base-check` says the same at any time.

`maint-install` sets up the daily maintenance job, through cron. It does not upgrade system
packages here.

## What is different on NetBSD

- pkgsrc has no `procs`, `duf`, `gum`, `doggo`, `jc`, `ouch`, `viddy`, `carapace`, `git-absorb`,
  `atuin`, `watchexec` or 1Password's `op`, so they are left out. The shared configuration works
  without them.
- Packages come before the base system on `PATH`, so tmux is the newer one from pkgsrc.
- pkgsrc names many commands after a version (`python3.13`, `uv-3.13`, `go127`, `lua5.4`), so
  the installer links the plain names in `~/.local/bin`. If one stops working after an upgrade
  to a new version, run `./bootstrap.sh --links-only`.
- NetBSD's Neovim comes without the syntax parsers other systems ship with it. They are built
  the first time you start it, which takes a few minutes. A Markdown or Lua file opened before
  that is done shows an error about a missing parser.
- Languages come from pkgsrc, not `mise`, and so do Neovim's language servers where it has them.
  `clangd` is large, so it is listed but switched off in `install/packages.txt`.

## What is in this layer

- `bootstrap.sh`: installs the packages and links everything
- `install/packages.txt`: the package list
- `os/netbsd.zsh`: package shortcuts, tmux on login ([the list](aliases.md))
- `os/netbsd.capabilities`: how Core's `up` and `core-doctor` work here
- `scripts/netbsd-pkg.sh`: the update steps, and the base system reminder
- `test/`: `gmake test` runs anywhere; `test/full-install.sh` runs in a NetBSD virtual machine
- `core/`: the shared layer, vendored from
  [dotfiles-core](https://github.com/dotgibson/dotfiles-core). Never edit it here; it arrives
  as a pull request with each Core release

`gmake help` lists the local checks. The Makefile needs GNU make, which NetBSD calls `gmake`.

## License

MIT. See [`LICENSE`](LICENSE).

<!-- Markdown Links & Images -->
[dotgibson-shield]: https://img.shields.io/github/v/release/dotgibson/dotfiles-core?style=plastic&label=dotgibson&labelColor=181717&logo=data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAIAAAD8GO2jAAAF1klEQVR4nLSWbUxT7RnHr9PT09MXSltaoC9QXkqR16Iwhb0Iw8VYYE7jPri5aBaZzpmFZbpolpn4QeMyM%2BM%2B7MVt0Q9LNJIlxCzqxGWS6aKAig51vBQKIi3QltpCS0%2Fbc879pD1N3%2Bnz4fG5Pl2977v%2F331d131f5%2BZrddWQZAgAgy9uCRlefICzT6GeIsP%2FXF15kahmu9JglGmLRQoRQdIQWgu77BuWGe%2Fo%2BOqym8odApaWomTT1%2Bl2HqirahaTuJ9kQMggkgYhDRGfRiQDZBi9fuf52%2BD7l1b3ZhRcmq%2FMnBHmibuO7fvWoTalVoDjQRwL8RGgEOtzB0MbtBDnkRjGR0AgTK%2BQfNukr1LKXlhXKZpJSxTKGoFSq9vf16tQ8%2FiEh094Vu0L449mLGMup20DRWuFYVCiFm%2BvU36nTbOlMB%2BnCDxIOBzhvv6nFpc3TS0dUKDRHzh1Jk9O8wlPYN326Oa%2FJobnN8shAOxqKjrdXa8WSnGKWPewR%2FuHLG5P8oKUFJHi%2FH19F6UKEQ%2BnbJap27%2B%2BtWR15VAHgLkV%2F%2F0xW6OuQCfNE4PgmyX6f0xZKYbJDuj43lmtoYqHU%2FaZdwNXr4eoUG51zqgw%2B%2FCtrbm0UCeRynBhqVj2YC4RNC%2FuqStbKkydAODzeO7%2B6QYTpnOIYgB729R729RY9DAGafb0wDOHLwAA5vKK1mJNFoCpsxeLLn%2Fy91uU359719%2FfVXL%2BSM35IzU9rcXciCcQujz0imOfbGhOB0jkGo2hFQBW7Quzr0Zzq6vyBT%2FuKY%2BHErfBmQWLK1Lhr6l1OkleCqC0poPb%2FuTwv3OrA8DPDhgkokgLmLX77o86kqcGJmaj5xjr1JWlAAr1Js75MDEGAAI%2B1mvWX%2F1JY29XmYDPS5ZoNsrM24si1xSh3%2FRbGBYlz%2F73g41ztqliqYv1onyVHgDocMjjXASAKycavlqnZBHa2ajcasjv%2B8MbAPhRV9nI5MezB41crIPPHWOW9Gtl9XhDDCMCokIqSwGQ4shvyucFhEQCnqlSdm9k%2BdKt6XM%2FqO7aof7t8YbIIW5SHdpVIhUTAOAP0L8bmM3MHgJwByidQCgnhSmAqOEYnQ8AgRBr%2FuUzKsgggIs3pyVCfkeTCgAmFtaNOgm39C%2F3511r2W8JYvIAJbIaAwQ3vKAEoVgRaTQIBYKxqxgMs6euvdUXiQDgeHd5rV7K1fb2kC2rOgaYghQBMJ5grI3HUGuuhQiNIOWq8sy%2FLTgCKplgT0ZtCyprWw7%2FvKCyNr6yQqYg8cim59a9KQDnwv84R1%2F99UwAzsMya4vxeOYLN7YePGG%2BcAPjxXS%2BoavknFfOlRTAh8nHKNqLa1v2ZwK6dxQZtHk5ahu3%2FcYmLsoh%2B%2FsUgN%2BztDQzEvkYFBurGnan%2FS1%2B1P98L1FbxLIPzh193X%2FtwbmjiGUBYHd5nVFRCABPlxdtfh%2B3LHGKxof%2Bqo90C6yj58yi9Tm1kWjr94ZXsGhTuDuynAx2z0245yY4X06Kf9HWFd0N%2BuPbsUR64%2B3a57Erig2qIoOIlJSUNE69GWTZRFufXvRNL%2Fo2ywyJE1fMP6xWqHBEP5yfvP7%2FbAAAsFufG01mkVCqkGvLyrbNTD2mw9kfDckmE0oudx9rUZfhiF5Zd%2F%2F00QDF0NkBTJhanB3e0riHJIRKhXarqWfdu%2Bx0WnOot1ftuNR90lhQzEO0L7B2YvCm3b%2BWNI%2ByffSLq757%2BPcquYaIvBtgdcXycuzO9MzTFdccd9IwDNMVlDaXbzPXtxsVhQRDEQzl8i6d%2Buf12Y%2BONDVMo6vOfHWJxHLz3l811u8WAEZABCNAAHSI8n8k2HABKRJjLJ8JECxFMAE%2BHXhiGb7yn35vcCNDKVsEcSuv%2BEpn%2B7Etla0CwAQIOBLBhrkt85kAnwm8mX95e%2FTOa9vUZiIxQI43r0Kura9uN5SYNMoyuVDGZ2nK73C65iy28Rezo44152bSKYAvz3ifVA1lDn0WAAD%2F%2F%2FWvXexgMwqgAAAAAElFTkSuQmCC
[dotgibson-url]: https://github.com/dotgibson/dotfiles-core/releases/latest
[ci-shield]: https://img.shields.io/github/check-runs/dotgibson/dotfiles-NetBSD/main?style=plastic&logo=githubactions&logoColor=white&label=CI
[ci-url]: https://github.com/dotgibson/dotfiles-NetBSD/actions?query=branch%3Amain
[lastcommit-shield]: https://img.shields.io/github/last-commit/dotgibson/dotfiles-NetBSD?branch=main&style=plastic&logo=git&logoColor=white
[contributors-shield]: https://img.shields.io/github/contributors/dotgibson/dotfiles-NetBSD.svg?style=plastic&logo=github
[contributors-url]: https://github.com/dotgibson/dotfiles-NetBSD/graphs/contributors
[forks-shield]: https://img.shields.io/github/forks/dotgibson/dotfiles-NetBSD.svg?style=plastic&logo=github
[forks-url]: https://github.com/dotgibson/dotfiles-NetBSD/network/members
[stars-shield]: https://img.shields.io/github/stars/dotgibson/dotfiles-NetBSD.svg?style=plastic&logo=github
[stars-url]: https://github.com/dotgibson/dotfiles-NetBSD/stargazers
[issues-shield]: https://img.shields.io/github/issues/dotgibson/dotfiles-NetBSD?style=plastic&logo=github
[issues-url]: https://github.com/dotgibson/dotfiles-NetBSD/issues
[license-shield]: https://img.shields.io/github/license/dotgibson/dotfiles-NetBSD.svg?style=plastic
[license-url]: https://github.com/dotgibson/dotfiles-NetBSD/blob/main/LICENSE

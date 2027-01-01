#!/bin/sh
# test/full-install.sh — install everything on a throwaway NetBSD machine and check it.
# Run as root by .github/workflows/netbsd.yml. It creates a user and lets it become root, so
# never run it on a machine you keep; it refuses unless CI says it is one.
set -eu
[ "$(uname -s)" = NetBSD ] || { echo "NetBSD only" >&2; exit 1; }
[ "${GITHUB_ACTIONS:-${CI:-}}" = true ] || { echo "throwaway machines only (CI is not set)" >&2; exit 1; }
[ "$(id -u)" = 0 ] || { echo "needs root" >&2; exit 1; }

# README.md's commands for a new machine.
PKG_PATH="https://cdn.NetBSD.org/pub/pkgsrc/packages/NetBSD/$(uname -p)/$(uname -r)/All" pkg_add pkgin
pkgin -y update
pkgin -y install bash git sudo
echo '%wheel ALL=(ALL:ALL) NOPASSWD: ALL' >/usr/pkg/etc/sudoers.d/wheel
useradd -m -G wheel -s /bin/sh tester

# A copy the user owns, as a clone would be.
cp -R "$(pwd)" /home/tester/dotfiles-NetBSD
chown -R tester /home/tester/dotfiles-NetBSD
df -h
rc=0
su -l tester -c 'cd ~/dotfiles-NetBSD && bash test/full-install-user.sh' || rc=$?
if [ "$(getent passwd tester | cut -d: -f7)" = /usr/pkg/bin/zsh ]; then
  echo "  ok   zsh is the login shell"
else
  echo "FAIL: zsh is not the login shell: $(getent passwd tester)" >&2
  rc=1
fi
df -h
exit "$rc"

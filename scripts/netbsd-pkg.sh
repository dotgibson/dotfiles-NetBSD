#!/usr/bin/env bash
# scripts/netbsd-pkg.sh → ~/.local/bin/netbsd-pkg
# The steps os/netbsd.capabilities cannot say in one plain command.
#
#   netbsd-pkg pending        packages an upgrade would change, one name per line
#   netbsd-pkg upgrade [-y]   upgrade every package
#   netbsd-pkg cleanup [-y]   remove what nothing needs any more, then `base`
#   netbsd-pkg base           how the base system stands and how to update it
#
# pkgin takes its options only BEFORE the verb, and `up` adds -y at the end: that is why
# upgrade and cleanup are here at all. The base system is never changed from here.
set -uo pipefail
REPO_CONF=/usr/pkg/etc/pkgin/repositories.conf

# pkgin refreshes its catalogue only as root. So this fetches the repository's list into the
# cache directory itself, and only when it has changed, then compares it with what is installed.
# Packages are matched by where they live in pkgsrc (lang/nodejs24), because several versions of
# one name can be on offer at once. Exits non-zero only when it could not answer.
pending() {
  local repo dir list name base now
  repo="$(sed -n '/^[[:space:]]*[a-z]*:\/\//{p;q;}' "$REPO_CONF" 2>/dev/null)"
  [[ -n "$repo" ]] || return 1
  repo="${repo//\$arch/$(uname -p)}"
  name="$(uname -r)"
  repo="${repo//\$osrelease/${name%%_*}}"
  dir="${XDG_CACHE_HOME:-$HOME/.cache}/dotfiles-core/netbsd-pkg"
  list="$dir/pkg_summary.bz2"
  mkdir -p "$dir" || return 1
  local -a newer=()
  [[ -s "$list" ]] && newer=(-z "$list")
  curl -fsSL --max-time 150 -R ${newer[@]+"${newer[@]}"} -o "$list.new" "$repo/pkg_summary.bz2" || return 1
  if [[ -s "$list.new" ]]; then mv "$list.new" "$list"; else rm -f "$list.new"; fi
  # "<installed> <on offer>" for each package whose version differs.
  while read -r name now; do
    base="${name%-*}"
    pkg_admin pmatch "$base>${name##*-}" "$now" && echo "$base"
  done < <(awk -F= '
    $1 == "PKGNAME" { n = $2 }
    $1 == "PKGPATH" { p = $2 }
    $0 == ""        { if (NR == FNR) have[p] = n; else if ((p in have) && have[p] != n) print have[p], n; n = p = "" }
    ' <(pkg_info -X -a; echo) <(bunzip2 -c "$list"; echo))
  return 0
}

base() {
  echo "NetBSD base system: $(uname -r) $(uname -p)"
  echo "  'up' does not update it, and NetBSD has no command that installs single patches."
  echo "  A newer release is installed whole: https://www.netbsd.org/docs/guide/en/chap-upgrading.html"
}

cmd="${1:-}"
(($#)) && shift
case "$cmd" in
pending) pending ;;
upgrade) sudo pkgin "$@" upgrade ;;
cleanup)
  rc=0
  sudo pkgin "$@" autoremove || rc=$?
  echo
  base
  exit "$rc"
  ;;
base) base ;;
*)
  echo "usage: netbsd-pkg pending | upgrade [-y] | cleanup [-y] | base" >&2
  exit 2
  ;;
esac

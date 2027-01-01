#!/usr/bin/env bash
# test/check-packages.sh — is install/packages.txt well-formed, and does every name in it
# still exist in the NetBSD package repository? Installs nothing.
#
# The duplicate check runs anywhere. Resolution runs on NetBSD only: the
# netbsd workflow runs it in a virtual machine.
#
# Exit codes: 0 fine (or not NetBSD) · 1 could not check · 2 a name failed.
set -uo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." || exit 1
# shellcheck source=core/lib/ux.sh
source core/lib/ux.sh || exit 1
# shellcheck source=core/lib/bootstrap-lib.sh
source core/lib/bootstrap-lib.sh || exit 1

manifest="${1:-install/packages.txt}"
# The same parser bootstrap.sh uses, so this checks the names that would be installed.
pkgs=()
blib_read_pkgs_into pkgs "$manifest" || exit 1
((${#pkgs[@]})) || {
  echo "$manifest parsed to zero package names" >&2
  exit 1
}
echo "$manifest: ${#pkgs[@]} names"

rc=0
dupes="$(printf '%s\n' "${pkgs[@]}" | sort | uniq -d)"
if [[ -n "$dupes" ]]; then
  printf 'listed twice:\n%s\n' "$dupes" >&2
  rc=2
fi

if [[ "$(uname -s)" != NetBSD ]]; then
  echo "not NetBSD: names not looked up (the netbsd workflow does that)"
  exit "$rc"
fi

avail="$(pkgin avail 2>/dev/null)"
# An empty catalogue would call every name missing. That is not an answer.
[[ -n "$avail" ]] || {
  echo "pkgin has no catalogue yet: run 'sudo pkgin update' first" >&2
  exit 1
}
missing=()
for p in "${pkgs[@]}"; do
  grep -qE "^$p-[0-9][^ -]* " <<<"$avail" || missing+=("$p")
done
if ((${#missing[@]})); then
  printf 'not in the package repository:\n' >&2
  printf '    %s\n' "${missing[@]}" >&2
  echo "Look for a new name with 'pkgin search', or see https://pkgsrc.se" >&2
  exit 2
fi
echo "all names resolve"
exit "$rc"

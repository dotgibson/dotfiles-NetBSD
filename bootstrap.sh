#!/usr/bin/env bash
# dotfiles-NetBSD/bootstrap.sh
# ──────────────────────────────────────────────────────────────────────────────
# Provision a NetBSD box from binary packages and wire up the dotfiles. Idempotent, safe
# to re-run. This is the OS-NATIVE layer; Core (zsh/tmux/nvim/git) is vendored under core/.
#
# SHAPE: this file DECLARES what it is and DEFINES the hooks that are NetBSD's, then hands
# over to Core's bootstrap driver, blib_main (core/lib/bootstrap-lib.sh): the flag loop, the
# escalator, the sudo keepalive, the Core symlinks, the os/ overlays, the ~/.zshrc loader,
# the login shell and the closing report all run from that one definition.
#
# BEFORE THE FIRST RUN: NetBSD has no pkgin, no bash, no git and no sudo, and this script needs
# all four. README.md ("Getting Started") has the root commands.
# ──────────────────────────────────────────────────────────────────────────────
# `-E` so the ERR trap below fires inside functions too.
set -eEuo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
# zsh/zshenv.zsh points every new shell here, so .zshrc has to land here too, whatever the
# shell running this exports.
export ZDOTDIR="$CONFIG/zsh"

# ── what this bootstrap IS (read by blib_main) ────────────────────────────────
# shellcheck disable=SC2034  # read by the vendored driver, which shellcheck cannot see
BOOTSTRAP_NAME="NetBSD"
# shellcheck disable=SC2034
BOOTSTRAP_OS=netbsd
# A package that did not install is exit 1: a skipped name is a rename or a drop.
# shellcheck disable=SC2034
BOOTSTRAP_STRICT_DEFAULT=1
# shellcheck disable=SC2034
BLIB_STRICT_WHY="a package that did not install is exit 1 here, always"

# shellcheck disable=SC2329  # the hooks below are called by the vendored driver
bootstrap_usage() {
  cat <<'USAGE'
bootstrap.sh — provision a NetBSD box and wire up dotfiles.

  ./bootstrap.sh                 full: packages + symlinks + zsh as the login shell
  ./bootstrap.sh --links-only    just (re)create symlinks (no packages)
  ./bootstrap.sh --dry-run       preview EVERYTHING, change nothing

Needs pkgin, bash, git and sudo first; README.md has the root commands.

Exit codes: 0 wired and every install completed · 1 wired, but something did not
  install (listed above the exit line) · 2 usage.
USAGE
}

# ── vendored core/ present? (inline: can't source a lib out of core/ before this) ─
for _req in core/zsh/loader.zsh core/lib/ux.sh core/lib/bootstrap-lib.sh; do
  [[ -e "$DOTFILES/$_req" ]] || {
    echo "vendored core/ missing or incomplete (need $_req) — run make sync in dotfiles-core" >&2
    exit 1
  }
done
unset _req
# shellcheck source=core/lib/ux.sh
source "$DOTFILES/core/lib/ux.sh"
# shellcheck source=core/lib/bootstrap-lib.sh
source "$DOTFILES/core/lib/bootstrap-lib.sh"

# Fail loud and located. The BASH_SUBSHELL guard matters: `-E` carries the trap into
# substitutions, where a `read` returning 1 at EOF is normal. A `return N` is the driver
# handing its verdict up, and it has already said why.
_bootstrap_err() {
  local rc="$1" line="$2" cmd="$3"
  ((BASH_SUBSHELL > 0)) && return 0
  [[ "$cmd" == return* ]] && return 0
  blib_warn "bootstrap FAILED (exit $rc) at ${BASH_SOURCE[0]}:${line}: ${cmd}"
  exit "$rc"
}
trap '_bootstrap_err "$?" "$LINENO" "$BASH_COMMAND"' ERR

# ── guard ─────────────────────────────────────────────────────────────────────
# Only a run that would INSTALL needs NetBSD. Links and previews are allowed anywhere, so
# `make test` proves the wiring on the Linux runner too.
# shellcheck disable=SC2329
bootstrap_guard() {
  [[ "$(uname -s)" == NetBSD ]] && return 0
  if ((BLIB_LINKS_ONLY)) || _blib_dry; then
    blib_warn "this is not NetBSD — going on, because this run installs nothing"
    return 0
  fi
  echo "This bootstrap targets NetBSD; uname says $(uname -s)." >&2
  exit 1
}

# ── the package list ──────────────────────────────────────────────────────────
# blib_read_pkgs_into, not mapfile over a process substitution: that would lose the read's
# exit status and turn a missing list into an empty one.
PKGS=()
_netbsd_packages() {
  blib_read_pkgs_into PKGS "$DOTFILES/install/packages.txt" || exit 1
  ((${#PKGS[@]})) || {
    blib_warn "no packages parsed from $DOTFILES/install/packages.txt — refusing to continue"
    exit 1
  }
}

# shellcheck disable=SC2329
bootstrap_check() {
  _blib_dry || return 0
  _netbsd_packages
  blib_say "would install ${#PKGS[@]} packages with pkgin: ${PKGS[*]}"
}

# shellcheck disable=SC2329
bootstrap_provision() {
  _netbsd_packages
  # No full upgrade here, and never the base system: updating is `up`'s job.
  blib_say "pkgin catalogue"
  blib_priv pkgin -y update

  blib_say "packages (${#PKGS[@]} from install/packages.txt)"
  local log rc=0 line
  log="$(mktemp "${TMPDIR:-/tmp}/netbsd-packages.XXXXXX")" || exit 1
  blib_priv pkgin -y install "${PKGS[@]}" 2>&1 | tee "$log" || rc=$?
  # pkgin installs what it can, so its exit status does not say what is missing. Its
  # messages do.
  while IFS= read -r line; do
    blib_note_fail "packages: $line"
    rc=0
  done < <(grep -E "not available in the repository|^pkg_add: |errors: [1-9]" "$log")
  ((rc == 0)) || blib_note_fail "packages: pkgin exited $rc (its last words are above)"
  rm -f "$log"
}

# ── this repo's own links ─────────────────────────────────────────────────────
# shellcheck disable=SC2329
bootstrap_wire_post_loader() {
  if blib_want zsh; then
    blib_link "$DOTFILES/zsh/zshenv.zsh" "$HOME/.zshenv"
    blib_link "$DOTFILES/zsh/zprofile.zsh" "$CONFIG/zsh/.zprofile"
  fi
  # What os/netbsd.capabilities runs by name.
  blib_link "$DOTFILES/scripts/netbsd-pkg.sh" "$HOME/.local/bin/netbsd-pkg"
  _netbsd_plain_names
}

# _netbsd_plain_names — pkgsrc names many commands after a version: ruby40, python3.13,
# uv-3.13, go127, lua5.4.
# So the newest of each gets its plain name in ~/.local/bin, unless the system has one.
# shellcheck disable=SC2329
_netbsd_plain_names() {
  local name f newest
  for name in ruby gem irb bundle python3 pip uv uvx ruff go gofmt lua; do
    [[ -x "/usr/pkg/bin/$name" ]] && continue
    newest=""
    for f in "/usr/pkg/bin/$name"[0-9][0-9] "/usr/pkg/bin/$name"[0-9][0-9][0-9] \
      "/usr/pkg/bin/$name".[0-9][0-9] "/usr/pkg/bin/$name"[0-9].[0-9] \
      "/usr/pkg/bin/$name"-[0-9].[0-9][0-9]; do
      [[ -x "$f" ]] && newest="$f"
    done
    [[ -n "$newest" ]] && blib_link "$newest" "$HOME/.local/bin/$name"
  done
  return 0
}

# shellcheck disable=SC2329
bootstrap_closing() { # <degraded 0|1>
  # shellcheck disable=SC2034  # read by the driver's closing line
  BLIB_NEXT_HINT="open a new shell or: exec zsh — then verify with:  core-doctor"
  return 0
}

blib_main "$@"

#!/usr/bin/env bash
# test/full-install-user.sh — the part of full-install.sh that runs as an ordinary user.
set -uo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." || exit 1
rc=0
ok() { printf '  ok   %s\n' "$*"; }
bad() {
  printf '  FAIL %s\n' "$*" >&2
  rc=1
}
check() { # check <what> <command...>
  local what="$1" out
  shift
  if out="$("$@" 2>&1)"; then ok "$what"; else bad "$what: $(tail -n 15 <<<"$out")"; fi
}
section() { printf '\n== %s\n' "$*"; }
export DOTFILES_NO_AUTOTMUX=1 TERM=xterm-256color

section "package names"
sudo pkgin -y update
test/check-packages.sh || bad "check-packages"

section "bootstrap"
./bootstrap.sh || bad "bootstrap exited $?"
section "bootstrap again changes nothing"
if ./bootstrap.sh >/tmp/second.log 2>&1; then ok "second run"; else bad "second run: $(tail -n 30 /tmp/second.log)"; fi
export PATH="$HOME/.local/bin:$PATH"

section "every tool is on PATH"
for t in zsh tmux eza bat fd rg zoxide fzf delta btop tldr dust sd gron glow xh yq jnv \
  jj difft ast-grep lnav gping hyperfine shellcheck shfmt starship yazi lazygit gh sesh uv nvim \
  tree-sitter gmake node npm python3 pip ruby gem go cargo lua stylua gopls golangci-lint buf ruff \
  curl wget jq w3m direnv gawk; do
  command -v "$t" >/dev/null || bad "missing: $t"
done

# Mason installs these two with gem, and both compile something.
check "gem builds ruby-lsp and rubocop" gem install --no-document --install-dir /tmp/gems ruby-lsp rubocop

section "the shell"
zsh -lic 'core-doctor' </dev/null 2>&1 | tail -n 60
complaint="$(zsh -lic true </dev/null 2>&1 >/dev/null)"
if [[ -z "$complaint" ]]; then ok "zsh starts without a complaint"; else bad "zsh says: $complaint"; fi
addresses="$(zsh -ic localip </dev/null 2>/dev/null)"
if [[ "$addresses" == *.*.* ]]; then ok "localip: $addresses"; else bad "localip printed: $addresses"; fi

section "updates"
netbsd-pkg base || bad "netbsd-pkg base"
netbsd-pkg pending >/tmp/pending || bad "netbsd-pkg pending exited $?"
echo "pending: $(wc -l </tmp/pending)"
cat /tmp/pending
while read -r p; do
  pkg_info | grep -q "^$p-[0-9]" || bad "pending names $p, which is not installed"
done </tmp/pending

section "up"
release="$(uname -rv)"
for mode in -n -y; do
  if out="$(zsh -ic "up $mode" </dev/null 2>&1)"; then
    ok "up $mode: $(tail -n 8 <<<"$out")"
  else
    bad "up $mode: $(tail -n 30 <<<"$out")"
  fi
done
netbsd-pkg pending >/tmp/pending || bad "netbsd-pkg pending after up exited $?"
cat /tmp/pending
if [[ -s /tmp/pending ]]; then bad "packages are still waiting after up"; else ok "nothing left to upgrade"; fi
if [[ "$(uname -rv)" == "$release" ]]; then ok "up left the base system alone"; else bad "up changed the base system"; fi

section "tmux"
check "tmux starts" tmux new-session -d -s t
# Set by the last line of Core's tmux.conf, so it proves the whole file was read.
check "tmux read the configuration" tmux show-environment -g TMUX_PLUGIN_MANAGER_PATH
tmux show-messages | tail -n 5
check "status bar script" bash core/tmux/scripts/tmux-netinfo.sh
bash core/tmux/scripts/tmux-netinfo.sh
echo
tmux kill-server

section "facts Core may need"
t0=$SECONDS
timeout 20 sh -c 'sleep 9 >/dev/null 2>&1 & true'
echo "timeout came back after $((SECONDS - t0))s (9 would mean it waits for background children)"
CLIP_TTY=/tmp/clip.out bash core/bin/clip <<<"copied" || echo "clip failed"
od -c /tmp/clip.out 2>/dev/null | head -n 3
ulimit -a

section "Neovim"
timeout 600 nvim --headless '+Lazy! restore' +qa >/tmp/nvim.log 2>&1 || bad "plugin install: $(tail -n 20 /tmp/nvim.log)"
timeout 120 nvim --headless +qa 2>&1 | tee /tmp/nvim2.log
code=$?
if ((code)) || grep -qE 'E[0-9]+:|Error' /tmp/nvim2.log; then bad "Neovim starts with errors (exit $code)"; else ok "Neovim starts"; fi

section "daily job"
zsh -ic maint-install </dev/null || bad "maint-install"
if crontab -l | grep -F dotfiles-maint; then ok "scheduled in cron"; else bad "nothing in the crontab"; fi
timeout --foreground 1200 bash core/maint/dotfiles-maint.sh >/tmp/maint.log 2>&1 || bad "maint exited $?"
tail -n 80 /tmp/maint.log
if grep '✗' /tmp/maint.log; then
  bad "the daily job reported a failure"
  # Each step's own output goes to the log file, not to the screen.
  grep -vE '^\S*\[|nvim-treesitter/' "${XDG_STATE_HOME:-$HOME/.local/state}"/*/maint.log | tail -n 200
elif grep -q 'dotfiles-maint done' /tmp/maint.log; then
  ok "daily job"
else
  bad "the daily job did nothing"
fi
ls "$HOME/.local/share/nvim/mason/bin" 2>/dev/null

# TEMPORARY, to find two causes. 1: tmux starts that never answer, with and without kqueue.
tmux kill-server 2>/dev/null
for mode in kqueue poll kqueue poll; do
  hangs=0
  for i in {1..60}; do
    if [[ $mode == poll ]]; then export EVENT_NOKQUEUE=1; else unset EVENT_NOKQUEUE; fi
    timeout -k 2 20 tmux start-server \; show-environment -g TMUX_PLUGIN_MANAGER_PATH >/dev/null 2>&1
    (($? == 124)) && hangs=$((hangs + 1))
    timeout -k 2 5 tmux kill-server 2>/dev/null
    pkill -9 -u "$(id -u)" -x tmux
    ((hangs >= 5)) && break
  done
  echo "tmux $mode: $hangs hangs in $i starts"
done
unset EVENT_NOKQUEUE
# 2: the Neovim step, from no parsers at all.
log=$(echo "${XDG_STATE_HOME:-$HOME/.local/state}"/*/maint.log)
site="$HOME/.local/share/nvim/site"
echo "== first failure"
grep -n -A14 -E 'maint: neovim|Error|E5108|No such file|stack traceback' "$log" | grep -v '\[90m' | tail -n 60
for i in 1 2 3; do
  rm -rf "$site/parser" "$site/parser-info" "$site/queries"
  timeout 120 nvim --headless +qa >/dev/null 2>&1
  : >"$log"
  EVENT_NOKQUEUE=1 timeout --foreground 900 bash core/maint/dotfiles-maint.sh 2>&1 | grep neovim
  echo "== repeat $i: $(find "$site/parser" -type f | wc -l) parsers, $(find "$site/parser-info" -type f | wc -l) revisions"
  grep -n -A14 -E 'maint: neovim|Error|E5108|No such file|stack traceback' "$log" | grep -v '\[90m' | tail -n 40
done
# After the job, because that is what waits for the parsers to be built.
timeout 120 nvim --headless README.md +qa 2>&1 | tee /tmp/nvim3.log
code=$?
if ((code)) || grep -qE 'E[0-9]+:|Error' /tmp/nvim3.log; then bad "a Markdown file opens with errors (exit $code)"; else ok "a Markdown file opens"; fi

exit "$rc"

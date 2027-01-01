# zsh/zshenv.zsh → ~/.zshenv. Point ZDOTDIR at ~/.config/zsh so the rest of the shell
# config lives under XDG. Keep this file tiny — it runs for EVERY zsh (incl. scripts).
#
# Do NOT rename this to plain `zshenv` to match the symlink: the .zsh suffix is what
# puts it in front of the lint gate's `git ls-files '*.zsh'` (#451).
export ZDOTDIR="${XDG_CONFIG_HOME:-$HOME/.config}/zsh"

# Packages first: NetBSD's own PATH puts /usr/pkg/bin last, so an older tmux in the base system
# would win over the one installed here. Here and not in the interactive layer, so that scripts
# and the daily job see the same commands.
# This repo's bin/ goes before them, for its tmux.
() {
  local bin="$1/bin"
  case ":$PATH" in
  ":$bin:/usr/pkg/bin:"*) ;;
  *) [[ -d /usr/pkg/bin ]] && export PATH="$bin:/usr/pkg/bin:/usr/pkg/sbin:$PATH" ;;
  esac
} "${${(%):-%x}:A:h:h}"

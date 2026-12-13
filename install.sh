#!/usr/bin/env bash
# Installs Omega from this clone: symlinks ~/.claude/omega and ~/.claude/skills/wrap
# here, so `git pull` updates it, and sources the launchers from your shell rc.
# Safe to re-run. Usage: ./install.sh
set -euo pipefail

src="$(cd -P "$(dirname "$0")" && pwd)"
die() {
	echo "omega: $*" >&2
	exit 1
}

home="$(cd -P "$HOME" && pwd)"
[[ "$src" != "$home/.claude/omega" && "$src" != "$home/.claude/skills/wrap" ]] ||
	die "this clone sits where Omega links to; clone it elsewhere, for example ~/.claude/omega-src"
command -v jq >/dev/null || die "jq not found; install it (brew install jq) and re-run"
command -v claude >/dev/null || die "claude not found; install Claude Code first"
IFS=. read -r major minor patch <<<"$(claude --version | awk '{print $1}')"
patch=${patch%%[!0-9]*} # 2.1.300-rc.1 -> 300
((major > 2 || (major == 2 && (minor > 1 || (minor == 1 && patch >= 271))))) ||
	die "Claude Code 2.1.271 or later required; run: claude update"

# Point $1 at $2, moving anything else already there to a timestamped backup
# outside ~/.claude/skills, where a backed-up skill would still load.
link() {
	local path=$1 target=$2 bak
	[[ "$(readlink "$path" 2>/dev/null)" != "$target" ]] || return 0
	if [[ -e "$path" || -L "$path" ]]; then
		bak="$HOME/.claude/omega-backups/$(basename "$path").$(date +%Y%m%d%H%M%S)"
		mkdir -p "$(dirname "$bak")"
		mv "$path" "$bak"
		echo "Moved the old $path to $bak; port any edits you made to ~/.claude/omega.local.json or your rc file (see README)"
	fi
	mkdir -p "$(dirname "$path")"
	ln -s "$target" "$path"
	echo "Linked $path -> $target"
}
link "$HOME/.claude/omega" "$src/omega"
link "$HOME/.claude/skills/wrap" "$src/skills/wrap"

# shellcheck disable=SC2016 # $HOME stays literal in the rc file.
line='source "$HOME/.claude/omega/omega.sh"'
shell="${SHELL:-}"
case "${shell##*/}" in
zsh) rc="${ZDOTDIR:-$HOME}/.zshrc" ;;
bash)
	rc="$HOME/.bashrc"
	if [[ "$(uname)" == Darwin ]]; then
		# Creating .bash_profile would stop bash reading an existing .profile.
		rc="$HOME/.bash_profile"
		[[ -e "$rc" || ! -e "$HOME/.profile" ]] || rc="$HOME/.profile"
	fi
	;;
*) rc="" ;;
esac
if [[ -z "$rc" ]]; then
	echo "Your shell (${shell##*/}) is not supported by the launchers. Start Omega from zsh or bash."
elif grep -qsE '^[[:space:]]*(source|\.)[[:space:]].*omega/omega\.sh' "$rc"; then
	echo "$rc already sources the launchers"
else
	printf '\n# Omega launchers: https://github.com/bakirgdev/omega\n%s\n' "$line" >>"$rc"
	echo "Added the launchers to $rc"
fi

for var in CLAUDE_CODE_SUBAGENT_MODEL_FORCE CLAUDE_CODE_EFFORT_LEVEL CLAUDE_CODE_DISABLE_EXPLORE_PLAN_AGENTS; do
	if [[ -n "${!var:-}" ]] || grep -qs "\"$var\"" "$HOME/.claude/settings.json" "$HOME/.claude/settings.local.json"; then
		echo "Warning: $var is set, and it overrides Omega's models, effort or Explore (see README)"
	fi
done
for f in builder reviewer Explore; do
	[[ ! -e "$HOME/.claude/agents/$f.md" ]] || echo "Old Omega agent found: ~/.claude/agents/$f.md. Delete it: it changes plain claude sessions."
done

echo "Done. Open a new terminal and run claude-omega. Update with: git -C \"$src\" pull"

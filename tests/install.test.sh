#!/usr/bin/env bash
# Runs install.sh twice in a temporary home with a stub `claude`, and checks the
# links, the single rc line, the backup and the version check. Usage: tests/install.test.sh
set -euo pipefail

root="$(cd -P "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -r "$tmp"' EXIT
home="$tmp/home with space"
mkdir -p "$home/.claude/omega" "$home/.claude/skills/wrap" "$tmp/bin"
echo old >"$home/.claude/omega/orchestrator.md" # an old copied install
echo mine >"$home/.claude/skills/wrap/SKILL.md" # the user's own skill named wrap
# shellcheck disable=SC2016 # the rc line holds a literal $HOME.
echo '# source "$HOME/.claude/omega/omega.sh"' >"$home/.zshrc" # commented out, so not installed
# shellcheck disable=SC2016 # expands when the stub runs.
printf '#!/bin/sh\necho "${STUB_VERSION:-2.1.346} (Claude Code)"\n' >"$tmp/bin/claude"
chmod +x "$tmp/bin/claude"
fail=0

result() {
	if [[ "$2" == "$3" ]]; then
		echo "ok   $1"
	else
		echo "FAIL $1"
		echo "     want: $2"
		echo "     got:  $3"
		fail=1
	fi
}

run() { HOME="$home" SHELL=/bin/zsh ZDOTDIR="" PATH="$tmp/bin:$PATH" "$root/install.sh"; }
run >/dev/null
run >/dev/null

result "omega link" "$root/omega" "$(readlink "$home/.claude/omega")"
result "wrap link" "$root/skills/wrap" "$(readlink "$home/.claude/skills/wrap")"
result "old install backed up" old "$(cat "$home"/.claude/omega-backups/omega.*/orchestrator.md)"
result "own wrap skill moved out of skills" "mine|" "$(cat "$home"/.claude/omega-backups/wrap.*/SKILL.md)|$(find "$home/.claude/skills" -name 'wrap.*')"
# shellcheck disable=SC2016 # the rc line holds a literal $HOME.
result "rc line added once" 1 "$(grep -c '^source "$HOME/.claude/omega/omega.sh"' "$home/.zshrc")"
result "launchers load from rc" "claude-omega: function" "$(HOME="$home" zsh -c ". \"$home/.zshrc\"; whence -w claude-omega")"
result "prerelease version accepted" 0 "$(STUB_VERSION=2.1.400-rc.1 run >/dev/null 2>&1 && echo 0 || echo 1)"
result "old Claude Code refused" 1 "$(STUB_VERSION=2.1.270 run >/dev/null 2>&1 && echo 0 || echo 1)"

# macOS bash with only a .profile: the line goes there, and no .bash_profile appears.
bhome="$tmp/bash home"
mkdir -p "$bhome"
touch "$bhome/.profile"
HOME="$bhome" SHELL=/bin/bash PATH="$tmp/bin:$PATH" "$root/install.sh" >/dev/null
if [[ "$(uname)" == Darwin ]]; then
	result "bash rc is .profile" "1|no" "$(grep -c omega.sh "$bhome/.profile")|$([[ -e "$bhome/.bash_profile" ]] && echo yes || echo no)"
else
	result "bash rc is .bashrc" 1 "$(grep -c omega.sh "$bhome/.bashrc")"
fi
result "clone inside the link target refused" 1 "$(mkdir -p "$tmp/h3/.claude" && cp -R "$root" "$tmp/h3/.claude/omega" && HOME="$tmp/h3" PATH="$tmp/bin:$PATH" "$tmp/h3/.claude/omega/install.sh" >/dev/null 2>&1 && echo 0 || echo 1)"

exit "$fail"

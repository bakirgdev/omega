#!/usr/bin/env bash
# Sources omega.sh in zsh and bash with a stub `claude` and checks the exact
# arguments each launcher passes, then checks the naming hook and agents.json. Usage: tests/launchers.test.sh
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
launchers="$root/omega/omega.sh"
home="$(mktemp -d)"
trap 'rm -r "$home"' EXIT
mkdir -p "$home/.claude/omega"
printf '{"a": 1}\n' >"$home/.claude/omega/agents.json"
fail=0

check() {
	local shell=$1 cmd=$2 want=$3 got
	# shellcheck disable=SC2016 # $* and $1 must expand inside the child shell.
	got="$(HOME="$home" "$shell" -c 'claude() { printf "%s|" "$@"; }; . "$1"; '"$cmd" _ "$launchers")"
	if [[ "$got" == "$want" ]]; then
		echo "ok   $shell: $cmd"
	else
		echo "FAIL $shell: $cmd"
		echo "     want: $want"
		echo "     got:  $got"
		fail=1
	fi
}

base="--model|opus|--effort|xhigh|--append-system-prompt-file|$home/.claude/omega/orchestrator.md|--agents|{\"a\": 1}|--settings|$home/.claude/omega/settings.json|"

for shell in zsh bash; do
	if ! command -v "$shell" >/dev/null; then
		echo "FAIL $shell: not installed"
		fail=1
		continue
	fi
	check "$shell" 'claude-omega' "${base}--permission-mode|auto|"
	check "$shell" 'claude-omega-dsp' "${base}--dangerously-skip-permissions|"
	check "$shell" 'claude-omega -c "fix the bug"' "${base}--permission-mode|auto|-c|fix the bug|"
done

# The naming hook: a title from the first prompt, nothing for named sessions or slash commands.
name() {
	local input=$1 want=$2 got
	got="$(printf '%s' "$input" | "$root/omega/name-session.sh" | jq -r '.hookSpecificOutput.sessionTitle // empty')"
	if [[ "$got" == "$want" ]]; then
		echo "ok   name-session: ${want:-no title}"
	else
		echo "FAIL name-session: $input"
		echo "     want: $want"
		echo "     got:  $got"
		fail=1
	fi
}
name '{"prompt": "Fix the flaky auth tests in api/ please"}' 'omega-fix-flaky-auth-tests'
name '{"prompt": "make sure my cchk script does not break omega"}' 'omega-cchk-script-break-omega'
name '{"prompt": "rename this", "session_title": "mine"}' ''
name '{"prompt": "/wrap"}' ''
name '{"prompt": "a to the"}' ''

# Every agent needs a description, a prompt and a model.
if jq -e 'to_entries | length == 3 and all(.value | (.description and .prompt and .model))' "$root/omega/agents.json" >/dev/null; then
	echo "ok   agents.json"
else
	echo "FAIL agents.json: invalid JSON, or an agent lacks description, prompt or model"
	fail=1
fi

exit "$fail"

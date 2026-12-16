#!/usr/bin/env bash
# Sources omega.sh in zsh and bash with a stub `claude` and checks the exact
# arguments each launcher passes, then checks the naming hook and agents.json. Usage: tests/launchers.test.sh
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
launchers="$root/omega/omega.sh"
tmp="$(mktemp -d)"
trap 'rm -r "$tmp"' EXIT
home="$tmp/home with space" # quoting check
bad="$tmp/bad"
mkdir -p "$home/.claude/omega" "$bad/.claude/omega"
printf '{"a": 1, "b": {"m": "x", "n": 1}}\n' >"$home/.claude/omega/agents.json"
printf '{"a": 1,\n' >"$bad/.claude/omega/agents.json"
fail=0

result() {
	local label=$1 want=$2 got=$3
	if [[ "$got" == "$want" ]]; then
		echo "ok   $label"
	else
		echo "FAIL $label"
		echo "     want: $want"
		echo "     got:  $got"
		fail=1
	fi
}

# check SHELL HOME COMMAND WANT: runs COMMAND with a stub claude that prints its arguments.
check() {
	local shell=$1 h=$2 cmd=$3 want=$4
	# shellcheck disable=SC2016 # $1 and $? must expand inside the child shell.
	result "$shell: $cmd" "$want" "$(HOME="$h" "$shell" -c 'claude() { printf "%s|" "$@"; }; . "$1"; '"$cmd"' 2>/dev/null || printf "rc=%s" "$?"' _ "$launchers")"
}

# The arguments a launcher passes for the given --agents JSON, before its own flags.
args() { printf '%s' "--model|opus|--effort|xhigh|--append-system-prompt-file|$home/.claude/omega/orchestrator.md|--agents|$1|--settings|$home/.claude/omega/settings.json|"; }
base="$(args '{"a":1,"b":{"m":"x","n":1}}')"

for shell in zsh bash; do
	if ! command -v "$shell" >/dev/null; then
		echo "FAIL $shell: not installed"
		fail=1
		continue
	fi
	check "$shell" "$home" 'claude-omega' "${base}--permission-mode|auto|"
	check "$shell" "$home" 'claude-omega-dsp' "${base}--dangerously-skip-permissions|"
	check "$shell" "$home" 'claude-omega -c "fix the bug"' "${base}--permission-mode|auto|-c|fix the bug|"
	check "$shell" "$home" 'OMEGA_MODEL=sonnet OMEGA_EFFORT=high claude-omega' "--model|sonnet|--effort|high|${base#--model|opus|--effort|xhigh|}--permission-mode|auto|"
	check "$shell" "$bad" 'claude-omega' 'rc=1'
done

# omega.local.json is merged over agents.json, and an invalid one stops the launcher.
printf '{"b": {"m": "y"}, "c": 2}\n' >"$home/.claude/omega.local.json"
check bash "$home" 'claude-omega' "$(args '{"a":1,"b":{"m":"y","n":1},"c":2}')--permission-mode|auto|"
# A worker with maxTurns gets the cap in its prompt, taken after the merge.
printf '{"b": {"maxTurns": 5, "prompt": "p"}}\n' >"$home/.claude/omega.local.json"
check bash "$home" 'claude-omega' "$(args '{"a":1,"b":{"m":"x","n":1,"maxTurns":5,"prompt":"p\n\nYou have at most 5 turns. If the work will not fit, finish a coherent part and report what is done and what is left."}}')--permission-mode|auto|"
printf '{' >"$home/.claude/omega.local.json"
check bash "$home" 'claude-omega' 'rc=1'

# The naming hook: a title from the first prompt, nothing for named sessions or slash commands.
name() {
	local input=$1 want=$2
	result "name-session: ${want:-no title} <- $input" "$want" \
		"$(printf '%s' "$input" | "$root/omega/name-session.sh" | jq -r '.hookSpecificOutput.sessionTitle // empty')"
}
name '{"prompt": "Fix the flaky auth tests in api/ please"}' 'omega-fix-flaky-auth-tests'
name '{"prompt": "make sure my cchk script does not break omega"}' 'omega-cchk-script-break-omega'
name '{"prompt": "popravi čudni bug u šifri"}' 'omega-popravi-udni-bug-ifri'
name '{"prompt": "rename this", "session_title": "mine"}' ''
name '{"prompt": "/wrap"}' ''
name '{"prompt": "a to the"}' ''

# Every agent orchestrator.md names exists, with a description, a prompt and a model.
# shellcheck disable=SC2016 # the backticks are literal Markdown.
named="$(grep -o '^- `[A-Za-z]*`' "$root/omega/orchestrator.md" | tr -d '`- ' | jq -Rsc 'split("\n") | map(select(. != ""))')"
result "agents.json defines $named" true \
	"$(jq --argjson n "$named" '. as $a | ($n | length > 0) and all($n[]; . as $k | $a | has($k)) and all($a[]; .description and .prompt and .model)' "$root/omega/agents.json")"

exit "$fail"

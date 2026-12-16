# shellcheck shell=bash
# Omega launchers for zsh and bash. Source this file from your shell rc.

# Reads only the user-level files: a repo's own copy would reach the system
# prompt before Claude Code's workspace trust check. The agents are passed
# inline because interactive sessions refuse an --agents file path.
# OMEGA_MODEL and OMEGA_EFFORT set the starting values; /model and /effort change them in the session.
# ~/.claude/omega.local.json, if present, is merged over agents.json, so your worker changes survive updates.
# Each worker's prompt then gets its maxTurns, since a model cannot plan around a cap it cannot see.
_claude_omega() {
	local dir="$HOME/.claude/omega" local_agents="$HOME/.claude/omega.local.json" agents
	local turns='map_values(if type == "object" and .maxTurns then .prompt += "\n\nYou have at most \(.maxTurns) turns. If the work will not fit, finish a coherent part and report what is done and what is left." else . end)'
	if [[ -f "$local_agents" ]]; then
		agents="$(jq -ces ".[0] * .[1] | $turns" "$dir/agents.json" "$local_agents")"
	else
		agents="$(jq -ce "$turns" "$dir/agents.json")"
	fi || {
		echo "omega: agents.json or omega.local.json is not valid JSON" >&2
		return 1
	}
	claude --model "${OMEGA_MODEL:-opus}" --effort "${OMEGA_EFFORT:-xhigh}" \
		--append-system-prompt-file "$dir/orchestrator.md" \
		--agents "$agents" \
		--settings "$dir/settings.json" "$@"
}

claude-omega() { _claude_omega --permission-mode auto "$@"; }

claude-omega-dsp() { _claude_omega --dangerously-skip-permissions "$@"; }

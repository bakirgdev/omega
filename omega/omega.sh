# shellcheck shell=bash
# Omega launchers for zsh and bash. Source this file from your shell rc.

# Reads only the user-level files: a repo's own copy would reach the system
# prompt before Claude Code's workspace trust check. The agents are passed
# inline because interactive sessions refuse an --agents file path.
# --model and --effort are starting values: /model and /effort change them in the session.
_claude_omega() {
	local agents
	agents="$(cat "$HOME/.claude/omega/agents.json")" || return
	claude --model opus --effort xhigh \
		--append-system-prompt-file "$HOME/.claude/omega/orchestrator.md" \
		--agents "$agents" \
		--settings "$HOME/.claude/omega/settings.json" "$@"
}

claude-omega() { _claude_omega --permission-mode auto "$@"; }

claude-omega-dsp() { _claude_omega --dangerously-skip-permissions "$@"; }

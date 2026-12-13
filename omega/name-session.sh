#!/usr/bin/env bash
# UserPromptSubmit hook for Omega sessions: names an unnamed session after its
# first prompt, so "Fix the flaky auth tests in api/" becomes omega-fix-flaky-auth-tests.
# A name you set with -n or /rename is never replaced.
set -euo pipefail

input=$(cat)
[[ -z "$(jq -r '.session_title // empty' <<<"${input}")" ]] || exit 0
prompt=$(jq -r '.prompt // empty' <<<"${input}")
[[ "${prompt}" != /* ]] || exit 0

slug=$(tr '[:upper:]' '[:lower:]' <<<"${prompt:0:500}" | tr -cs 'a-z0-9' '\n' | awk '
	BEGIN { n = split("a all also an and any are be but can could did do does for from have how i if in is it just let lets make me my need not of on or please should so sure that the then this to want we what will with would you", s, " "); for (i = 1; i <= n; i++) stop[s[i]] = 1 }
	length($0) > 1 && !($0 in stop) && k < 4 { out = out (k++ ? "-" : "") $0 }
	END { print out }')
[[ -n "${slug}" ]] || exit 0

jq -n --arg t "omega-${slug}" '{hookSpecificOutput: {hookEventName: "UserPromptSubmit", sessionTitle: $t}}'

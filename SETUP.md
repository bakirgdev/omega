# Omega setup

Instructions for an AI coding agent installing Omega for its user. "I" is the user.

1. If `~/.claude/omega-src` is a clone of https://github.com/bakirgdev/omega, run `git -C ~/.claude/omega-src pull`. If that path does not exist, run `git clone https://github.com/bakirgdev/omega ~/.claude/omega-src`. If it exists but is something else, stop and tell me.
2. Read `~/.claude/omega-src/install.sh` and tell me in two or three lines what it will change: two symlinks under `~/.claude`, one line in my shell rc file, nothing else. Run it only after I agree.
3. Relay its output. If it fails, show the error and stop; do not work around it or edit files by hand.
4. If it lists old Omega agent files, offer to delete them, and delete them only if I confirm.
5. Tell me: open a new terminal and run `claude-omega` for multi-part work, plain `claude` for quick tasks. Change the starting model or effort with `OMEGA_MODEL` and `OMEGA_EFFORT` in my rc file, or per session with `/model` and `/effort`. Update with `git -C ~/.claude/omega-src pull`.

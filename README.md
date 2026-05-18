# Claude Code Configuration

Project-local Claude Code setup.

## Contents

- `.claude/settings.json` — project settings; wires up the custom status line.
- `.claude/statusline.sh` — renders the status line. Reads the [status line JSON schema](https://code.claude.com/docs/en/statusline) on stdin and prints one line of ANSI-formatted text on stdout.
- `.claude/skills/` — project-scoped skills.

## Status line

![Status line preview](assets/statusline.png)

Left to right: git branch in red parentheses, bold-cyan model name, magenta effort level, context-window usage (green → yellow → red as it climbs), and session cost + elapsed time.

The cost is the running API spend for the session in USD, computed by multiplying the tokens used so far by the current model's per-token price. Cache reads and writes are billed at their discounted rates, so heavy cache hits visibly slow the number's climb. The timer next to it is total session duration.

### Setup

`settings.json` points `statusLine.command` at `.claude/statusline.sh`. Claude Code execs the script directly — it does **not** wrap it in `bash` — so the file must have the execute bit set:

```bash
chmod +x .claude/statusline.sh
```

Without it the status line silently stays blank: the spawn fails with `Permission denied` and Claude Code swallows the error.

### Persisting the executable bit in git

Git on Linux/macOS tracks the executable bit, but Windows checkouts drop it. Record it in the index so every clone picks it up:

```bash
git update-index --chmod=+x .claude/statusline.sh
```

### Dependencies

The script shells out to `jq` and `git`. Install `jq` with `apt install jq` or `brew install jq`.

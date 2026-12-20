# apple-reminders-calendar-mcp: plan

What's being built, in order. Agents work top to bottom; a scheduled run (`/autopilot`) may take any unticked item that
needs nothing from the owner. Tick an item only when it's done and checked (unit tests, `./scripts/e2e.sh`), with the date.

## Owner inbox (every ask lands here first, nothing is dropped)

One line per ask, in the owner's words in short, before any work starts:
`- [status] <date asked> <the ask> → <what done looks like> (<commit / where>)`

Statuses: `[ ]` planned · `[~]` started · `[!]` blocked (why) · `[-]` cancelled by the owner · `[?]` waiting on the owner · `[x]` done and checked.
Re-asked: add `re-asked <date>: <why it wasn't done>` to the same line.

- [x] 2026-11-29 "Build code mode for the apple calendar reminders MCP" (Cloudflare Code Mode) → `run_code` tool, typed `api`, JavaScriptCore sandbox, no apply from code; unit + e2e checks (e199d37, PR #1)
- [x] 2026-11-29 "Check also performance improvements" → measured code mode vs. classic calls; reads 3–4× faster with identical output (e199d37, PR #1)
- [x] 2026-11-29 "Publish 0.6.0" → GitHub release v0.6.0 with the .mcpb, personal-data check, re-downloaded and compared (tag v0.6.0 at ba210df)
- [x] 2026-12-19 "Fix the MCP" (a moved due date left the old time alarm, so the reminder stayed in Today) → the time alarm follows the due date; unit + e2e checks (0.6.1)

## Now

## Features to add

## Waiting on you

## Owner decides later

- Turn on `--code-mode` (only `run_code` + `apply_changes` listed) in the owner's own Claude Code config.

## Done

- 0.6.0 (2026-11-29): code mode, faster reads.

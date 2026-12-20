# Changelog

## 0.6.1 — 2026-12-19

- Fix: changing a reminder's due date left its time alarm at the old time, so Reminders.app kept showing the reminder as overdue under the old date. A new due time now moves the time alarm to it; a day-only or cleared due date removes it. "Before due" and place alarms stay (a cleared due date also drops "before due" alarms). Alarms given in the same update are kept as given. The preview says when an alarm moves or goes.
- e2e: 173 checks here (calendar-write checks skip on an account that can't add calendars).

## 0.6.0 — 2026-11-29

- **Code mode**: new `run_code` tool runs JavaScript against a typed `api` (the read tools and `plan_changes`) in a JavaScriptCore sandbox with no network, files or timers, and returns only what it prints. It has a 30 s limit, 500 api calls and 100 KB of output. `apply_changes` isn't reachable from code. `--code-mode` / `REMINDERS_MCP_CODE_MODE=1` lists only `run_code` and `apply_changes`.
- **Faster reads**: open reminders come from one ReminderKit fetch for all lists instead of one fetch per list that also loaded every completed reminder. Repeat and location alarms are looked up in one EventKit fetch when there are many. On 139 lists and 6,361 reminders, `reminders_get` went from 2.6 s to 0.7 s, with completed reminders from 6.5 s to 1.6 s, and `reminders_tags` from 2.3 s to 0.7 s. The output is identical.
- e2e: 180 checks.

## 0.5.1 — 2026-10-26

- Fix: an all-day event without an `end` lasted two days (it ended at midnight of the next day). It now covers its one day; an all-day `end` is the last day, inclusive.
- Fix: `create_event` / `update_event` showed `repeat` and `alarms` in the preview but didn't save them. Events now repeat (e.g. `{"every": "year"}` for an anniversary) and get alarms; `update_event` with `repeat` changes the series from that occurrence on, `"none"` stops it.
- `calendar_events` shows `repeat` and the alarm count.
- e2e: 171 checks.

## 0.5.0 — 2026-10-21

- **Images**: new `add_images` op attaches image files to a reminder (shown in Reminders.app like a dropped photo, synced through iCloud). JPEG/PNG/HEIC are kept; WebP and other formats are converted to JPEG; photos over 2048 px are scaled down. `reminders_get` shows `"images": count`. Uses ReminderKit's attachment context.

## 0.4.0 — 2026-10-20

- **List sections**: `reminders_lists` shows each list's sections; new `create_section` op; `update`/`create` take `section` (name or id, `null` takes the reminder out). Which section a reminder is in can't be read (Apple keeps it only in the database).
- **Location alarms**: `alarms` accepts `{when: arrive|leave, place, latitude, longitude, radius?}`; reads show `locationAlarm` ("arrive Office").
- e2e: 161 checks.

## 0.3.0 — 2026-10-19
- **Urgent** (read, filter, set), **start date**, **alarms** (at a time or before the due time), **repeat** (every day/week/month/year, interval, until).
- **Copy** a reminder — to any list, optionally renamed — with notes, dates, repeat, alarms, tags, flag, urgent and subtasks.
- **Subtasks**: add under a reminder.
- **Lists and groups**: create a list (optionally in a group), rename a list, create a group, move a list into or out of a group. Empty groups are listed.
- E2E: 145 checks (new: urgent, start, alarms, repeat, subtasks, copy, lists and groups); test cleanup also removes test groups.

## 0.2.0 — 2026-10-19
- **Claude Desktop extension** (`.mcpb`): double-click to install; appears under Connectors.
- **Automatic permission prompts**: the server re-launches itself as its own responsible process, so macOS asks for Reminders/Calendar access for it directly — even when the client app (e.g. Claude) has no Calendar usage description and macOS would otherwise refuse silently.
- Fix: lists, calendars, reminders and events created after the server started weren't found until a restart.
- Fix (install script): replace the binary instead of overwriting it in place (macOS killed the rewritten binary).
- E2E: calendar tests run; `e2e --cleanup` removes leftovers; waits for iCloud propagation. 111 checks.

## 0.1.1 — 2026-10-19
- Fix: lists ReminderKit doesn't return (e.g. shared lists) were missing from `reminders_lists`; every EventKit list is now included.
- End-to-end test suite (`swift run e2e`): black-box over MCP, independent checks, sandboxed and self-cleaning.

## 0.1.0 — 2026-10-18
First release.
- Read: lists **with their list groups**, reminders with **real tags**, **flags**, **subtask parents**, **link attachments**, notes, dates; tag counts; calendars and events.
- Change: create / move / complete / reopen / update reminders (incl. real tags and flags), create / update events.
- Safety: every change is a plan with a readable preview; applied by id after approval, with a JSON backup. No delete.

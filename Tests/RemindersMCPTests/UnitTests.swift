import Testing
import EventKit
import Foundation
@testable import RemindersMCP

@Suite struct TagNameTests {
    @Test func normalize() {
        #expect(TagName.normalize("#Errands") == "Errands")
        #expect(TagName.normalize("deep work") == "deep-work")
        #expect(TagName.normalize("5min") == "5min")
        #expect(TagName.normalize("a/b") == nil)
        #expect(TagName.normalize("#") == nil)
    }

    @Test func mergeKeepsSpellingAndIgnoresCase() {
        #expect(TagName.merge(["Work", "q1"], add: ["work", "nextactions"], remove: ["Q1"]) == ["Work", "nextactions"])
    }
}

@Suite struct DatesTests {
    @Test func dayAndTime() throws {
        let day = try #require(Dates.parse("2026-10-20"))
        #expect(day.allDay)
        let timed = try #require(Dates.parse("2026-10-20 14:30"))
        #expect(!timed.allDay)
        #expect(Dates.parse("next tuesday") == nil)
        #expect(Dates.components("2026-10-20")?.hour == nil)
        #expect(Dates.components("2026-10-20 14:30")?.hour == 14)
    }
}

@Suite struct CodeModeTests {
    /// A fake toolbox: no Reminders or Calendar involved.
    func runner(_ calls: Ref<[String]> = Ref([])) -> CodeRunner {
        CodeRunner { name, args in
            calls.value.append(name)
            switch name {
            case "reminders_get": return ["total": 2, "offset": 0, "reminders": [["id": "1", "title": "A", "tags": ["5min"]], ["id": "2", "title": "B"]]] as JSON
            case "plan_changes": return ["planId": "p1", "preview": ["1. update \"A\""], "next": "show it"] as JSON
            case "calendar_events": throw ToolError("\"to\" must be after \"from\".")
            default: return [] as [Any]
            }
        }
    }

    @Test func logsAndReturnValue() {
        let r = runner().run("""
        const { reminders } = api.reminders_get({ list: "Inbox" });
        console.log("count", reminders.length);
        return reminders.filter(r => r.tags?.includes("5min")).map(r => r.title);
        """)
        #expect(!r.isError)
        #expect(r.text == "count 2\n→ [\n  \"A\"\n]")
    }

    @Test func toolErrorsAreCatchable() {
        let r = runner().run("try { api.calendar_events({ from: '2026-02-01', to: '2026-01-01' }) } catch (e) { return 'caught: ' + e.message }")
        #expect(r.text.contains("caught: calendar_events: \"to\" must be after"))
        #expect(!r.isError)
        let u = runner().run("api.calendar_events({})")
        #expect(u.isError)
    }

    @Test func noApplyNoNetworkNoGlobals() {
        let calls = Ref<[String]>([])
        #expect(runner(calls).run("return typeof api.apply_changes").text == "undefined")
        #expect(runner().run("return [typeof fetch, typeof XMLHttpRequest, typeof setTimeout, typeof require, typeof native].join()").text
                == "undefined,undefined,undefined,undefined,undefined")
        #expect(runner().run("api.reminders_get = null; return typeof api.reminders_get").text == "function")
        #expect(calls.value.isEmpty)
    }

    @Test func plansAreReported() {
        let r = runner().run("const p = api.plan_changes({ operations: [{ op: 'complete', id: '1' }] }); return p.preview")
        #expect(r.planIds == ["p1"])
        #expect(r.text.contains("call apply_changes only after they approve"))
    }

    @Test func syntaxErrorsAndAwait() {
        #expect(runner().run("return (").isError)
        #expect(runner().run("const x = await Promise.resolve(41); return x + 1").text == "42")
        #expect(runner().run("throw new Error('boom')").text == "Error: boom")
        #expect(runner().run("await new Promise(() => {})").text.contains("didn't finish"))
    }

    @Test func timeLimitStopsLoops() {
        let r = runner()
        r.timeLimit = 1
        let started = Date()
        let out = r.run("while (true) {}")
        #expect(out.isError)
        #expect(out.text.contains("time limit"))
        #expect(Date().timeIntervalSince(started) < 5)
    }

    @Test func callAndOutputCaps() {
        let r = runner()
        r.maxCalls = 3
        #expect(r.run("for (let i = 0; i < 5; i++) api.reminders_tags()").text.contains("More than 3 api calls"))
        let big = runner()
        big.maxOutput = 100
        #expect(big.run("for (let i = 0; i < 100; i++) console.log('xxxxxxxxxx')").text.contains("output cut"))
    }

    @Test func declarationsCoverReadTools() {
        let d = CodeModeAPI.declarations(tools)
        #expect(d.contains("reminders_get(args?: {"))
        #expect(d.contains("sort?: \"created\" | \"due\" | \"modified\""))
        #expect(d.contains("plan_changes(args: { operations: Op[]"))
        #expect(!d.contains("apply_changes"))
    }
}

@Suite struct DueAlarmTests {
    let office: EKAlarm = { let a = EKAlarm(); a.structuredLocation = EKStructuredLocation(title: "Office"); a.proximity = .enter; return a }()
    func at(_ text: String) -> EKAlarm { EKAlarm(absoluteDate: Dates.parse(text)!.date) }

    @Test func aTimeAlarmMovesToTheNewDueTime() throws {
        let next = try #require(Schedule.alarms([at("2026-10-19 09:00")], followingDue: Dates.components("2026-12-21 14:30")))
        #expect(next.count == 1)
        #expect(next.first?.absoluteDate == Dates.parse("2026-12-21 14:30")?.date)
    }

    @Test func aDayOnlyOrClearedDueDropsTheTimeAlarm() throws {
        #expect(try #require(Schedule.alarms([at("2026-10-19 09:00")], followingDue: Dates.components("2026-12-21"))).isEmpty)
        #expect(try #require(Schedule.alarms([at("2026-10-19 09:00")], followingDue: nil)).isEmpty)
    }

    @Test func placeAndBeforeDueAlarmsStay() throws {
        let before = EKAlarm(relativeOffset: -900)
        let moved = try #require(Schedule.alarms([office, before, at("2026-10-19 09:00")], followingDue: Dates.components("2026-12-21")))
        #expect(moved.count == 2 && moved.contains { $0.structuredLocation?.title == "Office" } && moved.contains { $0.absoluteDate == nil && $0.relativeOffset == -900 })
        // Nothing to move: leave the reminder's alarms alone.
        #expect(Schedule.alarms([office, before], followingDue: Dates.components("2026-12-21 10:00")) == nil)
        // With no due date left there is nothing for "15 minutes before" to count from.
        let cleared = try #require(Schedule.alarms([office, before], followingDue: nil))
        #expect(cleared.count == 1 && cleared.first?.structuredLocation?.title == "Office")
    }
}

final class Ref<T> { var value: T; init(_ v: T) { value = v } }

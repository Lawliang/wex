#if os(macOS)
import Foundation
import Testing
@testable import Lostty

struct AgentLimitsTests {
    @Test func codexsLimitsComeFromItsSessionLine() throws {
        let line = #"{"timestamp":"t","type":"event_msg","payload":{"type":"token_count","rate_limits":{"primary":{"used_percent":92.0,"window_minutes":300,"resets_at":1797327201},"secondary":{"used_percent":74.0,"window_minutes":10080,"resets_at":1797729197}}}}"#
        let pair = try #require(AgentLimits.codex(line: line))
        #expect(pair.fiveHour == AgentLimits.Window(percent: 92, resetsAt: Date(timeIntervalSince1970: 1_797_327_201)))
        #expect(pair.week?.percent == 74)
        #expect(AgentLimits.codex(line: #"{"payload":{"type":"token_count"}}"#) == nil)
    }

    @Test func geminisLimitsComeFromAgyUsage() throws {
        let json = #"{"status":"SUCCESS","command":{"name":"usage","data":{"groups":[{"name":"Gemini Models","buckets":[{"id":"gemini-weekly","window":"weekly","remaining_fraction":0.54,"reset_time":"2026-12-20T01:08:40Z"},{"id":"gemini-5h","window":"5h","remaining_fraction":0.92,"reset_time":"2026-12-15T07:10:24Z"}]},{"name":"Claude and GPT models","buckets":[{"window":"weekly","remaining_fraction":1}]}]}}}"#
        let pair = try #require(AgentLimits.gemini(json: Data(json.utf8)))
        #expect(abs((pair.week?.percent ?? 0) - 46) < 0.001)
        #expect(abs((pair.fiveHour?.percent ?? 0) - 8) < 0.001)
        #expect(pair.week?.resetsAt == ISO8601DateFormatter().date(from: "2026-12-20T01:08:40Z"))
        #expect(AgentLimits.gemini(json: Data("{}".utf8)) == nil)
    }
}
#endif

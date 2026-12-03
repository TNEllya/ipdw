//
//  Lyrics.swift
//  ipdw
//
//  歌词模式的全部逻辑：LRC 解析 + 播放时钟（不依赖任何音乐 App）。
//  用户在设置里粘贴歌词，点「开始」后按真实时间推进；带 [mm:ss] 就精确同步，
//  只有纯文本则按每行 4 秒均匀推进。
//

import Foundation
import Combine

struct LyricLine: Identifiable, Equatable {
    let id: Int
    let time: Double
    let text: String
}

enum LyricsParser {
    /// 解析 LRC / 纯文本。返回按时间升序、id 连续的行。
    static func parse(_ raw: String) -> [LyricLine] {
        let text = raw.replacingOccurrences(of: "\r\n", with: "\n")
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return [] }

        let pattern = "\\[(\\d{1,3}):(\\d{1,2})(?:[.:](\\d{1,3}))?\\]"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }

        var parsed: [(Double, String)] = []

        for rawLine in text.components(separatedBy: "\n") {
            let ns = rawLine as NSString
            let matches = regex.matches(in: rawLine,
                                       range: NSRange(location: 0, length: ns.length))
            if matches.isEmpty {
                let trimmed = rawLine.trimmingCharacters(in: .whitespaces)
                if !trimmed.isEmpty { parsed.append((-1, trimmed)) }
                continue
            }

            guard let last = matches.last else { continue }
            let tail = last.range.location + last.range.length
            let content = tail < ns.length
                ? ns.substring(from: tail).trimmingCharacters(in: .whitespaces)
                : ""

            for match in matches {
                let minutes = Double(ns.substring(with: match.range(at: 1))) ?? 0
                let seconds = Double(ns.substring(with: match.range(at: 2))) ?? 0
                var fraction = 0.0
                if match.range(at: 3).location != NSNotFound {
                    let digits = ns.substring(with: match.range(at: 3))
                    if let value = Double(digits) {
                        fraction = digits.count >= 3 ? value / 1000 : value / 100
                    }
                }
                parsed.append((minutes * 60 + seconds + fraction, content))
            }
        }

        guard !parsed.isEmpty else { return [] }

        // 全部没有时间戳 → 均匀分配，每行 4 秒
        if parsed.allSatisfy({ $0.0 < 0 }) {
            parsed = parsed.enumerated().map { (Double($0.offset) * 4.0, $0.element.1) }
        } else {
            // 零星几行没时间戳 → 丢掉（LRC 里的标题行通常是 [ti:] 之类）
            parsed = parsed.filter { $0.0 >= 0 }
            parsed.sort { $0.0 < $1.0 }
        }

        return parsed.enumerated().map { LyricLine(id: $0.offset, time: $0.element.0, text: $0.element.1) }
    }
}

/// 歌词播放时钟：start / pause / reset，全部按真实时间算，不用 Timer
final class LyricsEngine: ObservableObject {
    @Published private(set) var lines: [LyricLine] = []
    @Published private(set) var isRunning = false
    @Published private(set) var accumulated: Double = 0

    private var anchor = Date()

    func load(_ raw: String) {
        lines = LyricsParser.parse(raw)
        if !isRunning { accumulated = 0 }
    }

    func start() {
        guard !isRunning else { return }
        anchor = Date()
        isRunning = true
    }

    func pause(at now: Date = Date()) {
        guard isRunning else { return }
        accumulated += now.timeIntervalSince(anchor)
        isRunning = false
    }

    func toggle(at now: Date = Date()) {
        if isRunning { pause(at: now) } else { start() }
    }

    func reset() {
        isRunning = false
        accumulated = 0
        anchor = Date()
    }

    func elapsed(at now: Date) -> Double {
        accumulated + (isRunning ? now.timeIntervalSince(anchor) : 0)
    }

    /// 当前应该高亮的行，第一行之前返回 -1
    func currentIndex(at now: Date) -> Int {
        guard !lines.isEmpty else { return -1 }
        let t = elapsed(at: now)
        var index = -1
        for line in lines {
            if line.time <= t { index = line.id } else { break }
        }
        return index
    }

    /// 最后一行结束后的总时长（用于进度条）
    var totalDuration: Double {
        guard let last = lines.last else { return 0 }
        return max(last.time + 4, 1)
    }
}

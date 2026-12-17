import Foundation
import HealthKit

/// ヘルスケアの歩数を読む（書き込みはしない）。
/// iPhoneとApple Watchの重なりは、ヘルスケア側でまとめた合計を使う。
/// 結果は必ずメインスレッドで返す
final class StepReader {
    static var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    private let health = HKHealthStore()
    private let stepType = HKQuantityType(.stepCount)
    private var observer: HKObserverQuery?

    /// 許可の画面をもう出したかどうか。
    /// 「許可しない」を選んだかどうかは、iOSの仕様でアプリからはわからない。
    func isConnected(_ done: @escaping (Bool) -> Void) {
        guard Self.isAvailable else { done(false); return }
        health.getRequestStatusForAuthorization(toShare: [], read: [stepType]) { status, _ in
            DispatchQueue.main.async { done(status == .unnecessary) }
        }
    }

    func requestAccess(_ done: @escaping () -> Void) {
        guard Self.isAvailable else { done(); return }
        health.requestAuthorization(toShare: [], read: [stepType]) { _, _ in
            DispatchQueue.main.async { done() }
        }
    }

    /// 歩数が増えたら知らせる（アプリを開いているあいだ）
    func startObserving(_ changed: @escaping () -> Void) {
        guard observer == nil else { return }
        let query = HKObserverQuery(sampleType: stepType, predicate: nil) { [weak self] _, completion, error in
            completion()
            let failed = error != nil
            DispatchQueue.main.async {
                // 失敗したら、次に開いたときに登録し直す
                if failed { self?.observer = nil } else { changed() }
            }
        }
        observer = query
        health.execute(query)
    }

    /// 1日ごとの歩数。キーは 2026-12-17 の形。育て始めた日と6日前の、早いほうから今日まで
    func dailySteps(from startDay: String?, _ done: @escaping ([String: Int]?) -> Void) {
        // 端末が和暦の設定でも西暦で扱う
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd"

        let now = Date()
        let today = calendar.startOfDay(for: now)
        var from = calendar.date(byAdding: .day, value: -6, to: today) ?? today
        if let startDay, let start = formatter.date(from: startDay) {
            from = min(from, calendar.startOfDay(for: start))
        }
        let begin = from

        let query = HKStatisticsCollectionQuery(
            quantityType: stepType,
            quantitySamplePredicate: HKQuery.predicateForSamples(withStart: begin, end: now),
            options: .cumulativeSum,
            anchorDate: today,
            intervalComponents: DateComponents(day: 1)
        )
        query.initialResultsHandler = { _, result, _ in
            var days: [String: Int]?
            if let result {
                var found: [String: Int] = [:]
                result.enumerateStatistics(from: begin, to: now) { item, _ in
                    if let sum = item.sumQuantity() {
                        found[formatter.string(from: item.startDate)] = Int(sum.doubleValue(for: .count()))
                    }
                }
                days = found
            }
            let answer = days
            DispatchQueue.main.async { done(answer) }
        }
        health.execute(query)
    }
}

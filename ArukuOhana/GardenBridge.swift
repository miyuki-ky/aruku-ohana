import Foundation
import UIKit
import WebKit

/// 画面（index.html）と、iPhoneの機能（歩数・保存・お知らせ）をつなぐ
@MainActor
final class GardenBridge: NSObject, ObservableObject {
    let webView: WKWebView
    private let steps = StepReader()
    private let store = GardenStore()
    private let reminder = ReminderScheduler()
    private var startDay: String?
    private var pageReady = false

    override init() {
        webView = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())
        super.init()
        webView.configuration.userContentController.add(self, name: "garden")
        webView.navigationDelegate = self
        webView.isOpaque = false
        webView.backgroundColor = UIColor(named: "LaunchBackground")
        webView.scrollView.backgroundColor = UIColor(named: "LaunchBackground")
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.allowsLinkPreview = false
        loadPage()
    }

    private func loadPage() {
        pageReady = false
        guard let url = Bundle.main.url(forResource: "index", withExtension: "html") else {
            assertionFailure("index.html がアプリに入っていません")
            return
        }
        webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
    }

    /// ヘルスケアから歩数を読み、画面に渡す
    func refreshSteps() {
        guard pageReady else { return }
        steps.isConnected { [weak self] connected in
            guard let self, connected else { return }
            self.steps.startObserving { [weak self] in self?.sendSteps() }
            self.sendSteps()
        }
    }

    private func sendSteps() {
        steps.dailySteps(from: startDay) { [weak self] days in
            // nil は読み取り失敗（ロック中など）。前の記録を残す
            guard let self, let days else { return }
            self.send("steps", ["days": days])
        }
    }

    private func send(_ name: String, _ payload: [String: Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: payload),
              let json = String(data: data, encoding: .utf8) else { return }
        webView.evaluateJavaScript("window.app.\(name)(\(json)); null", completionHandler: nil)
    }

    private func boot() {
        pageReady = true
        let saved: Any = store.load() ?? NSNull()
        if !StepReader.isAvailable {
            send("boot", ["state": saved, "health": "none"])
            return
        }
        steps.isConnected { [weak self] connected in
            guard let self else { return }
            self.send("boot", ["state": saved, "health": connected ? "ok" : "ask"])
            self.refreshSteps()
        }
    }

    private func connectHealth() {
        steps.requestAccess { [weak self] in
            guard let self else { return }
            self.steps.isConnected { connected in
                self.send("health", ["status": connected ? "ok" : "ask"])
                self.refreshSteps()
            }
        }
    }
}

extension GardenBridge: WKScriptMessageHandler {
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let type = body["type"] as? String else { return }
        switch type {
        case "ready":
            boot()
        case "save":
            if let text = body["state"] as? String { store.save(text) }
        case "start":
            startDay = body["day"] as? String
            refreshSteps()
        case "connect":
            connectHealth()
        case "bloom":
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        case "water":
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        case "reminder":
            let on = body["on"] as? Bool ?? false
            let hour = body["hour"] as? Int ?? 20
            let minute = body["minute"] as? Int ?? 0
            reminder.set(on: on, hour: hour, minute: minute) { [weak self] accepted in
                self?.send("reminder", ["on": on && accepted, "denied": on && !accepted])
            }
        default:
            break
        }
    }
}

extension GardenBridge: WKNavigationDelegate {
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        loadPage()
    }
}

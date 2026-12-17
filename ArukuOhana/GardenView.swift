import SwiftUI
import WebKit

/// お花の画面（index.html）を表示する
struct GardenView: UIViewRepresentable {
    let bridge: GardenBridge

    func makeUIView(context: Context) -> WKWebView { bridge.webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

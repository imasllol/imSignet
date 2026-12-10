import SwiftUI
import UIKit
import WebKit

@main struct imSignetApp: App {
    var body: some Scene { WindowGroup { Editor().ignoresSafeArea(.container, edges: .all) } }
}
struct Editor: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> EditorController { EditorController() }
    func updateUIViewController(_ controller: EditorController, context: Context) {}
}

// The native shell loads only bundled code. Catalog pages open outside the shell.
final class EditorController: UIViewController, WKNavigationDelegate, WKDownloadDelegate, UIDocumentPickerDelegate {
    private var web: WKWebView!
    private var entry: URL?
    private var files: [ObjectIdentifier: URL] = [:]
    private var exports: [URL] = []
    private var activeExport: URL?
    override func viewDidLoad() {
        super.viewDidLoad()
        let cfg = WKWebViewConfiguration(); cfg.websiteDataStore = .default()
        web = WKWebView(frame: .zero, configuration: cfg)
        web.navigationDelegate = self; web.uiDelegate = self
        web.allowsBackForwardNavigationGestures = false
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = .systemBackground
        view.addSubview(web)
        NSLayoutConstraint.activate([web.topAnchor.constraint(equalTo: view.topAnchor),web.bottomAnchor.constraint(equalTo: view.bottomAnchor),web.leadingAnchor.constraint(equalTo: view.leadingAnchor),web.trailingAnchor.constraint(equalTo: view.trailingAnchor)])
        guard let u = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "Web") else { return }
        entry = u; web.loadFileURL(u, allowingReadAccessTo: u.deletingLastPathComponent())
    }
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let u = action.request.url else { decisionHandler(.cancel); return }
        if u.scheme == "blob", action.shouldPerformDownload { decisionHandler(.download); return }
        if u.isFileURL && u.standardizedFileURL.path == entry?.standardizedFileURL.path { decisionHandler(.allow); return }
        if u.scheme == "https", action.navigationType == .linkActivated { UIApplication.shared.open(u) }
        decisionHandler(.cancel)
    }
    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) { download.delegate = self }
    func download(_ download: WKDownload, decideDestinationUsing response: URLResponse, suggestedFilename: String, completionHandler: @escaping (URL?) -> Void) {
        let stem = (URL(fileURLWithPath: suggestedFilename).deletingPathExtension().lastPathComponent).filter { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" }
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("imSignet-" + UUID().uuidString, isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let out = dir.appendingPathComponent((stem.isEmpty ? "Edited" : String(stem.prefix(80))) + ".ipa")
            files[ObjectIdentifier(download)] = out; completionHandler(out)
        } catch { completionHandler(nil); failure() }
    }
    func downloadDidFinish(_ download: WKDownload) {
        guard let u = files.removeValue(forKey: ObjectIdentifier(download)) else { return }; exports.append(u); presentNext()
    }
    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        if let u = files.removeValue(forKey: ObjectIdentifier(download)) { removeTemp(u) }; failure()
    }
    private func presentNext() {
        guard activeExport == nil, !exports.isEmpty else { return }
        guard presentedViewController == nil else { DispatchQueue.main.asyncAfter(deadline: .now()+0.4) { [weak self] in self?.presentNext() }; return }
        let u = exports.removeFirst(); activeExport = u
        let picker = UIDocumentPickerViewController(forExporting: [u], asCopy: true); picker.delegate = self; picker.isModalInPresentation = true; present(picker, animated: true)
    }
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) { finishedExport() }
    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) { finishedExport() }
    private func finishedExport() { if let u = activeExport { removeTemp(u) }; activeExport = nil; presentNext() }
    private func removeTemp(_ u: URL) { try? FileManager.default.removeItem(at: u.deletingLastPathComponent()) }
    private func failure() { web.evaluateJavaScript("toast('Не удалось сохранить IPA в Файлы')", completionHandler: nil) }
}
extension EditorController: WKUIDelegate {
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.targetFrame == nil, navigationAction.navigationType == .linkActivated, let url = navigationAction.request.url, url.scheme == "https" { UIApplication.shared.open(url) }; return nil
    }
}

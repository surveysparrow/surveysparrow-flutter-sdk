import UIKit
import Flutter

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    e2eCaptureLogs(); e2eWriteWindow(); URLProtocol.registerClass(E2EOffline.self) // test hooks
    GeneratedPluginRegistrant.register(with: self)
    if let registrar = registrar(forPlugin: "spotcheck_e2e") { // test hook
      FlutterMethodChannel(name: "spotcheck_e2e/extras", binaryMessenger: registrar.messenger()).setMethodCallHandler { call, result in
        if call.method == "get" { result(e2eOptions().merging(["ss_docs": FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].path]) { given, _ in given }) } else if call.method == "log" { print(call.arguments as? String ?? ""); result(nil) } else { result(FlutterMethodNotImplemented) }
      }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

/// Test hook for the SpotCheck device tests: launch arguments (-ss_email x) as options.
func e2eOptions() -> [String: String] {
  UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain).filter { $0.key.hasPrefix("ss_") }.mapValues { "\($0)" }
}

/// In a device test everything the app prints goes to Documents/ss_e2e.log, which the tests read.
func e2eCaptureLogs() {
  guard !e2eOptions().isEmpty else { return }
  let file = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("ss_e2e.log").path
  for stream in [stdout, stderr] { freopen(file, "a", stream); setvbuf(stream, nil, _IONBF, 0) }
}

/// The window's size and safe rows in points, for the tests that check where the card is drawn.
func e2eWriteWindow() {
  guard !e2eOptions().isEmpty else { return }
  DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
    guard let window = UIApplication.shared.connectedScenes.compactMap({ ($0 as? UIWindowScene)?.windows.first }).first else { return }
    let b = window.bounds, i = window.safeAreaInsets
    let text = "{\"width\":\(b.width),\"height\":\(b.height),\"top\":\(i.top),\"bottom\":\(b.height - i.bottom)}"
    try? text.write(to: FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("ss_e2e_window.json"), atomically: true, encoding: .utf8)
  }
}

/// Offline for the native requests while Documents/ss_e2e_offline exists: a simulator shares the Mac's network.
final class E2EOffline: URLProtocol {
  override class func canInit(with request: URLRequest) -> Bool {
    FileManager.default.fileExists(atPath: FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("ss_e2e_offline").path)
  }
  override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
  override func startLoading() { client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet)) }
  override func stopLoading() {}
}

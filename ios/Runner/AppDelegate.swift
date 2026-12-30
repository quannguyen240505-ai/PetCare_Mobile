import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "PetDocumentBridge") {
      PetDocumentBridge.register(with: registrar)
    }
  }
}

private final class PetDocumentBridge: NSObject, FlutterPlugin, UIDocumentPickerDelegate {
  private var pending: FlutterResult?
  private var stagedExport: URL?
  private let limit = 5 * 1024 * 1024

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "petcare/pet_documents", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(PetDocumentBridge(), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard pending == nil, let presenter = presenter() else { result(ioError()); return }
    let picker: UIDocumentPickerViewController
    switch call.method {
    case "pick":
      picker = UIDocumentPickerViewController(documentTypes: ["com.adobe.pdf", "public.jpeg", "public.png", "org.webmproject.webp"], in: .import)
    case "save":
      guard let args = call.arguments as? [String: Any],
            let data = args["bytes"] as? FlutterStandardTypedData,
            let name = args["name"] as? String, !name.isEmpty, !name.contains("/"), !name.contains("\\"),
            name != ".", name != "..", (1...limit).contains(data.data.count) else { result(ioError()); return }
      let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
      do {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        let file = directory.appendingPathComponent(name)
        try data.data.write(to: file, options: [.atomic, .completeFileProtection])
        stagedExport = directory
        picker = UIDocumentPickerViewController(url: file, in: .exportToService)
      } catch {
        try? FileManager.default.removeItem(at: directory)
        result(ioError())
        return
      }
    default:
      result(FlutterMethodNotImplemented)
      return
    }
    pending = result
    picker.delegate = self
    presenter.present(picker, animated: true)
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    if stagedExport != nil { finish(true); return }
    guard let url = urls.first else { finish(nil); return }
    let maxBytes = limit
    DispatchQueue.global(qos: .userInitiated).async {
      let access = url.startAccessingSecurityScopedResource()
      defer { if access { url.stopAccessingSecurityScopedResource() } }
      let response: Any
      do {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        var bytes = Data()
        while let chunk = try handle.read(upToCount: 16384), !chunk.isEmpty {
          if bytes.count + chunk.count > maxBytes { break }
          bytes.append(chunk)
        }
        let fileSize = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize
        if bytes.isEmpty || fileSize != bytes.count {
          response = FlutterError(code: "INVALID_PET_DOCUMENT_SIZE", message: nil, details: nil)
        } else {
          response = ["name": url.lastPathComponent, "bytes": FlutterStandardTypedData(bytes: bytes)]
        }
      } catch { response = self.ioError() }
      DispatchQueue.main.async { self.finish(response) }
    }
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) { finish(nil) }

  private func finish(_ value: Any?) {
    if let directory = stagedExport { try? FileManager.default.removeItem(at: directory) }
    stagedExport = nil
    let reply = pending
    pending = nil
    reply?(value)
  }

  private func presenter() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    var top = scenes.flatMap { $0.windows }.first { $0.isKeyWindow }?.rootViewController
    while let next = top?.presentedViewController { top = next }
    return top
  }

  private func ioError() -> FlutterError { FlutterError(code: "PET_DOCUMENT_IO", message: nil, details: nil) }
}

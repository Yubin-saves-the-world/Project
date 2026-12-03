import Flutter
import UIKit
import UserNotifications
import Vision

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "MovidTextRecognizer") {
      MovidTextRecognizer.register(messenger: registrar.messenger())
    }
  }
}

enum MovidTextRecognizer {
  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "movid/text_recognition", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      guard call.method == "recognize",
            let args = call.arguments as? [String: Any],
            let path = args["path"] as? String else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard #available(iOS 16.0, *) else {
        result(FlutterError(code: "UNSUPPORTED", message: "iOS 16 이상에서 사용할 수 있어요.", details: nil))
        return
      }
      guard let image = UIImage(contentsOfFile: path)?.cgImage else {
        result(FlutterError(code: "IMAGE", message: "사진을 열 수 없어요.", details: nil))
        return
      }
      DispatchQueue.global(qos: .userInitiated).async {
        let request = VNRecognizeTextRequest()
        request.revision = VNRecognizeTextRequestRevision3
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["ko-KR", "en-US"]
        request.usesLanguageCorrection = false
        let handler = VNImageRequestHandler(cgImage: image, orientation: orientation(of: path), options: [:])
        do {
          try handler.perform([request])
          let lines = rows(from: request.results ?? [])
          DispatchQueue.main.async { result(lines) }
        } catch {
          DispatchQueue.main.async {
            result(FlutterError(code: "FAILED", message: "글자를 읽지 못했어요.", details: nil))
          }
        }
      }
    }
  }

  private static func rows(from observations: [VNRecognizedTextObservation]) -> [String] {
    let sorted = observations.sorted { $0.boundingBox.midY > $1.boundingBox.midY }
    var rows: [[VNRecognizedTextObservation]] = []
    for item in sorted {
      if let last = rows.last?.last,
         abs(last.boundingBox.midY - item.boundingBox.midY) < max(last.boundingBox.height, item.boundingBox.height) * 0.5 {
        rows[rows.count - 1].append(item)
      } else {
        rows.append([item])
      }
    }
    return rows.map { row in
      row.sorted { $0.boundingBox.minX < $1.boundingBox.minX }
        .compactMap { $0.topCandidates(1).first?.string }
        .joined(separator: " ")
    }
  }

  private static func orientation(of path: String) -> CGImagePropertyOrientation {
    guard let image = UIImage(contentsOfFile: path) else { return .up }
    switch image.imageOrientation {
    case .down: return .down
    case .left: return .left
    case .right: return .right
    case .upMirrored: return .upMirrored
    case .downMirrored: return .downMirrored
    case .leftMirrored: return .leftMirrored
    case .rightMirrored: return .rightMirrored
    default: return .up
    }
  }
}

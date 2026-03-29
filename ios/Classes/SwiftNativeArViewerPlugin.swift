import Flutter
import UIKit
import RealityKit
import ARKit

public class SwiftNativeArViewerPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "native_ar_viewer", binaryMessenger: registrar.messenger())
    let instance = SwiftNativeArViewerPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "launchAR" else {
      result(FlutterMethodNotImplemented)
      return
    }

    guard let args = call.arguments as? [String: Any],
          let path = args["path"] as? String else {
      result(false)
      return
    }

    let scale = args["scale"] as? Double ?? 1.0

    guard let rootViewController = topViewController() else {
      result(false)
      return
    }

    let arVC = ARModelViewController(filePath: path, scale: scale)
    arVC.modalPresentationStyle = .fullScreen
    rootViewController.present(arVC, animated: true) {
      result(true)
    }
  }

  private func topViewController() -> UIViewController? {
    let keyWindow = UIApplication.shared.windows.filter { $0.isKeyWindow }.first
    if var topController = keyWindow?.rootViewController {
      while let presentedViewController = topController.presentedViewController {
        topController = presentedViewController
      }
      return topController
    }
    return nil
  }
}

class ARModelViewController: UIViewController {
  private let filePath: String
  private let scale: Double
  private var arView: ARView!

  init(filePath: String, scale: Double) {
    self.filePath = filePath
    self.scale = scale
    super.init(nibName: nil, bundle: nil)
  }

  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func viewDidLoad() {
    super.viewDidLoad()

    arView = ARView(frame: view.bounds)
    arView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    view.addSubview(arView)

    let config = ARWorldTrackingConfiguration()
    config.planeDetection = .horizontal
    arView.session.run(config)

    let fileURL = URL(fileURLWithPath: filePath)

    do {
      let modelEntity = try ModelEntity.loadModel(contentsOf: fileURL)
      modelEntity.scale = SIMD3<Float>(repeating: Float(scale))

      let anchor = AnchorEntity(.plane(.horizontal, classification: .any, minimumBounds: .zero))
      anchor.addChild(modelEntity)
      arView.scene.addAnchor(anchor)
    } catch {
      dismiss(animated: true)
      return
    }

    let closeButton = UIButton(type: .system)
    closeButton.setTitle("Close", for: .normal)
    closeButton.setTitleColor(.white, for: .normal)
    closeButton.backgroundColor = UIColor.black.withAlphaComponent(0.5)
    closeButton.layer.cornerRadius = 8
    closeButton.translatesAutoresizingMaskIntoConstraints = false
    closeButton.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
    view.addSubview(closeButton)

    NSLayoutConstraint.activate([
      closeButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
      closeButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
      closeButton.widthAnchor.constraint(equalToConstant: 80),
      closeButton.heightAnchor.constraint(equalToConstant: 40),
    ])
  }

  @objc private func closeTapped() {
    arView.session.pause()
    dismiss(animated: true)
  }
}

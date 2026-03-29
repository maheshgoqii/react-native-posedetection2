import UIKit
import AVKit
import MediaPipeTasksVision

@objc public protocol RCTPoseDetectionViewDelegate: AnyObject {
  func didDetectLandmarks(result: [String: Any])
}

@objc public class RCTPoseDetectionView: UIView, PoseLandmarkerServiceLiveStreamDelegate, PoseLandmarkerServiceVideoDelegate {
  
  @objc public weak var delegate: RCTPoseDetectionViewDelegate?
  
  private var previewLayer = AVCaptureVideoPreviewLayer()
  private var captureSession = AVCaptureSession()
  private var poseLandmarkerService: PoseLandmarkerService?
  
  private var cameraBufferQueue = DispatchQueue(label: "com.posedetection.cameraBufferQueue")
  private var lastFrameSize: CGSize = .zero
  private var poseLandmarkerServiceQueue = DispatchQueue(label: "com.posedetection.poseLandmarkerServiceQueue", attributes: .concurrent)
  
  // Players for Video Source
  private var player: AVPlayer?
  private var playerLayer: AVPlayerLayer?
  
  // Props
  @objc public var face: Bool = true
  @objc public var leftArm: Bool = true
  @objc public var rightArm: Bool = true
  @objc public var leftWrist: Bool = true
  @objc public var rightWrist: Bool = true
  @objc public var torso: Bool = true
  @objc public var leftLeg: Bool = true
  @objc public var rightLeg: Bool = true
  @objc public var leftAnkle: Bool = true
  @objc public var rightAnkle: Bool = true
  @objc public var frameLimit: Int = 20
  @objc public var hideSkeleton: Bool = false
  
  @objc public var sourceURL: String? {
    didSet {
      if sourceURL != oldValue {
        updateSource()
      }
    }
  }
  
  private var overlayView = OverlayView()
  
  public override init(frame: CGRect) {
    super.init(frame: frame)
    setupView()
  }
  
  public required init?(coder: NSCoder) {
    super.init(coder: coder)
    setupView()
  }
  
  private func setupView() {
    self.backgroundColor = .black
    
    // Setup Preview Layer for Camera
    previewLayer.session = captureSession
    previewLayer.videoGravity = .resizeAspectFill
    self.layer.addSublayer(previewLayer)
    
    // Setup Overlay
    overlayView.backgroundColor = .clear
    self.addSubview(overlayView)
    
    // Default to Live Stream
    setupPoseLandmarker(mode: .liveStream)
    print("Initial PoseLandmarker setup called")
    setupCamera()
  }
  
  public override func layoutSubviews() {
    super.layoutSubviews()
    previewLayer.frame = self.bounds
    playerLayer?.frame = self.bounds
    overlayView.frame = self.bounds
  }
  
  private func updateSource() {
    if let urlString = sourceURL, let url = URL(string: urlString) {
      stopCamera()
      setupPoseLandmarker(mode: .video)
      setupVideoPlayer(url: url)
    } else {
      stopVideo()
      setupPoseLandmarker(mode: .liveStream)
      setupCamera()
    }
  }
  
  private func setupCamera() {
    guard !captureSession.isRunning else { return }
    guard let videoDevice = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front) else { return }
    guard let videoDeviceInput = try? AVCaptureDeviceInput(device: videoDevice) else { return }
    
    captureSession.beginConfiguration()
    captureSession.inputs.forEach { captureSession.removeInput($0) }
    if captureSession.canAddInput(videoDeviceInput) {
      captureSession.addInput(videoDeviceInput)
    }
    
    let videoOutput = AVCaptureVideoDataOutput()
    videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
    videoOutput.setSampleBufferDelegate(self, queue: cameraBufferQueue)
    if captureSession.canAddOutput(videoOutput) {
      captureSession.addOutput(videoOutput)
    }
    
    // Configure all connections
    let connections = captureSession.connections + [previewLayer.connection].compactMap { $0 }
    connections.forEach { connection in
        if connection.isVideoOrientationSupported {
            connection.videoOrientation = .portrait
        }
        if connection.isVideoMirroringSupported {
            connection.automaticallyAdjustsVideoMirroring = false
            connection.isVideoMirrored = (videoDevice.position == .front)
        }
    }
    
    captureSession.commitConfiguration()
    
    DispatchQueue.global(qos: .userInitiated).async {
      self.captureSession.startRunning()
    }
    previewLayer.isHidden = false
  }
  
  private func stopCamera() {
    captureSession.stopRunning()
    previewLayer.isHidden = true
  }
  
  private func setupVideoPlayer(url: URL) {
    let asset = AVAsset(url: url)
    let playerItem = AVPlayerItem(asset: asset)
    player = AVPlayer(playerItem: playerItem)
    playerLayer = AVPlayerLayer(player: player)
    playerLayer?.videoGravity = .resizeAspect
    playerLayer?.frame = self.bounds
    if let layer = playerLayer {
      self.layer.insertSublayer(layer, below: overlayView.layer)
    }
    
    player?.play()
    
    // Start Processing Video
    Task {
      let durationInMs = asset.duration.seconds * 1000
      let result = await poseLandmarkerService?.detect(videoAsset: asset, durationInMilliseconds: durationInMs, inferenceIntervalInMilliseconds: 1000 / Double(frameLimit))
      // Handle completion if needed
    }
  }
  
  private func stopVideo() {
    player?.pause()
    playerLayer?.removeFromSuperlayer()
    player = nil
    playerLayer = nil
  }
  
  private func setupPoseLandmarker(mode: RunningMode) {
    let filename = "pose_landmarker_full"
    let fileType = "task"
    
    var modelPath = Bundle.main.path(forResource: filename, ofType: fileType)
    
    // Fallback: Check in the framework bundle
    if modelPath == nil {
        modelPath = Bundle(for: type(of: self)).path(forResource: filename, ofType: fileType)
    }
    
    // Fallback: Check all bundles
    if modelPath == nil {
        for bundle in Bundle.allFrameworks {
            if let path = bundle.path(forResource: filename, ofType: fileType) {
                modelPath = path
                break
            }
        }
    }
    
    print("PoseDetection: Searching for model \(filename).\(fileType)")
    print("PoseDetection: Final model path: \(modelPath ?? "NOT FOUND")")
    
    if mode == .liveStream {
      poseLandmarkerService = PoseLandmarkerService.liveStreamPoseLandmarkerService(
        modelPath: modelPath,
        numPoses: 1,
        minPoseDetectionConfidence: 0.5,
        minPosePresenceConfidence: 0.5,
        minTrackingConfidence: 0.5,
        liveStreamDelegate: self,
        delegate: .CPU // Use CPU to avoid GPU issues during debugging
      )
    } else {
      poseLandmarkerService = PoseLandmarkerService.videoPoseLandmarkerService(
        modelPath: modelPath,
        numPoses: 1,
        minPoseDetectionConfidence: 0.5,
        minPosePresenceConfidence: 0.5,
        minTrackingConfidence: 0.5,
        videoDelegate: self,
        delegate: .CPU // Use CPU to avoid GPU issues during debugging
      )
    }
    
    if poseLandmarkerService != nil {
      print("PoseLandmarkerService instance successfully created")
    } else {
      print("CRITICAL: PoseLandmarkerService instance creation FAILED (nil)")
    }
  }
  
  @objc public func switchCamera() {
    guard captureSession.isRunning else { return }
    captureSession.beginConfiguration()
    guard let currentInput = captureSession.inputs.first as? AVCaptureDeviceInput else { return }
    captureSession.removeInput(currentInput)
    
    let newPosition: AVCaptureDevice.Position = currentInput.device.position == .front ? .back : .front
    guard let newDevice = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: newPosition) else { return }
    guard let newInput = try? AVCaptureDeviceInput(device: newDevice) else { return }
    
    if captureSession.canAddInput(newInput) {
      captureSession.addInput(newInput)
    }
    
    // Reconfigure all connections for the new input/device
    let connections = captureSession.connections + [previewLayer.connection].compactMap { $0 }
    connections.forEach { connection in
        if connection.isVideoOrientationSupported {
            connection.videoOrientation = .portrait
        }
        if connection.isVideoMirroringSupported {
            connection.automaticallyAdjustsVideoMirroring = false
            connection.isVideoMirrored = (newPosition == .front)
        }
    }
    
    // Clear overlay to prevent stale landmarks
    DispatchQueue.main.async {
        self.overlayView.clear()
    }
    
    captureSession.commitConfiguration()
  }
  
  // MARK: - PoseLandmarkerServiceLiveStreamDelegate
  func poseLandmarkerService(_ poseLandmarkerService: PoseLandmarkerService, didFinishDetection result: ResultBundle?, error: Error?) {
    if let error = error {
        print("Pose detection error: \(error)")
    }
    
    guard let result = result, let poseResult = result.poseLandmarkerResults.first as? PoseLandmarkerResult else {
        return
    }
    
    // Debug print for landmarks
    if let count = poseResult.landmarks.first?.count {
        print("Detected \(count) landmarks")
    }

    DispatchQueue.main.async {
      self.processResult(poseResult, imageSize: result.size)
    }
  }
  
  // MARK: - PoseLandmarkerServiceVideoDelegate
  func poseLandmarkerService(_ poseLandmarkerService: PoseLandmarkerService, didFinishDetectionOnVideoFrame index: Int) {
    // Result handling for video mode usually comes back via the detect promise or a delegate.
    // In our PoseLandmarkerService implementation, video results are returned directly.
  }
  
  func poseLandmarkerService(_ poseLandmarkerService: PoseLandmarkerService, willBeginDetection totalframeCount: Int) {
    // Prep UI for processing
  }
  
  private func processResult(_ result: PoseLandmarkerResult, imageSize: CGSize) {
    if !hideSkeleton {
      updateOverlay(result, imageSize: imageSize)
    } else {
      overlayView.clear()
    }
    sendLandmarksToJS(result)
  }
  
  private func updateOverlay(_ result: PoseLandmarkerResult, imageSize: CGSize) {
    guard let landmarks = result.landmarks.first else {
      overlayView.clear()
      return
    }
    
    let offsetsAndScale = OverlayView.offsetsAndScaleFactor(forImageOfSize: imageSize, tobeDrawnInViewOfSize: self.bounds.size, withContentMode: .scaleAspectFill)
    
    var dots: [CGPoint] = []
    for (idx, landmark) in landmarks.enumerated() {
      if !face && idx <= 10 { continue }
      let x = CGFloat(landmark.x) * imageSize.width * offsetsAndScale.scaleFactor + offsetsAndScale.xOffset
      let y = CGFloat(landmark.y) * imageSize.height * offsetsAndScale.scaleFactor + offsetsAndScale.yOffset
      dots.append(CGPoint(x: x, y: y))
    }
    
    // Simplified lines for now, but we use the connections filter
    var lines: [Line] = []
    let connections = getConnections()
    
    for connection in connections {
      if connection.0 < landmarks.count && connection.1 < landmarks.count {
        let p1 = landmarks[connection.0]
        let p2 = landmarks[connection.1]
        
        let from = CGPoint(x: CGFloat(p1.x) * imageSize.width * offsetsAndScale.scaleFactor + offsetsAndScale.xOffset,
                           y: CGFloat(p1.y) * imageSize.height * offsetsAndScale.scaleFactor + offsetsAndScale.yOffset)
        let to = CGPoint(x: CGFloat(p2.x) * imageSize.width * offsetsAndScale.scaleFactor + offsetsAndScale.xOffset,
                         y: CGFloat(p2.y) * imageSize.height * offsetsAndScale.scaleFactor + offsetsAndScale.yOffset)
        lines.append(Line(from: from, to: to))
      }
    }
    
    overlayView.draw(poseOverlays: [PoseOverlay(dots: dots, lines: lines)], inBoundsOfContentImageOfSize: imageSize, imageContentMode: .scaleAspectFill)
  }
  
  private func getConnections() -> [(Int, Int)] {
    var connections: [(Int, Int)] = []
    if torso {
      connections.append(contentsOf: [(11, 12), (11, 23), (12, 24), (23, 24)])
    }
    if leftArm { connections.append((11, 13)) }
    if leftWrist { connections.append((13, 15)) }
    if rightArm { connections.append((12, 14)) }
    if rightWrist { connections.append((14, 16)) }
    if leftLeg { connections.append((23, 25)) }
    if leftAnkle { connections.append((25, 27)) }
    if rightLeg { connections.append((24, 26)) }
    if rightAnkle { connections.append((26, 28)) }
    return connections
  }
  
  private func sendLandmarksToJS(_ result: PoseLandmarkerResult) {
    guard let landmarks = result.landmarks.first else { return }
    
    var landmarkArray: [[String: Any]] = []
    for landmark in landmarks {
      landmarkArray.append([
        "x": landmark.x,
        "y": landmark.y,
        "z": landmark.z,
        "visibility": landmark.visibility ?? 0,
        "presence": landmark.presence ?? 0
      ])
    }

    var worldLandmarkArray: [[String: Any]] = []
    if let worldLandmarks = result.worldLandmarks.first {
      for landmark in worldLandmarks {
        worldLandmarkArray.append([
          "x": landmark.x,
          "y": landmark.y,
          "z": landmark.z,
          "visibility": landmark.visibility ?? 0,
          "presence": landmark.presence ?? 0
        ])
      }
    }

    let additionalData: [String: Any] = [
      "height": self.bounds.height,
      "width": self.bounds.width
    ]
    
    let resultDict: [String: Any] = [
      "landmarks": landmarkArray,
      "worldLandmarks": worldLandmarkArray,
      "additionalData": additionalData
    ]
    
    delegate?.didDetectLandmarks(result: resultDict)
  }

}

extension RCTPoseDetectionView: AVCaptureVideoDataOutputSampleBufferDelegate {
  public func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
    guard let imageBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
    let width = CVPixelBufferGetWidth(imageBuffer)
    let height = CVPixelBufferGetHeight(imageBuffer)
    self.lastFrameSize = CGSize(width: width, height: height)
    
    let timestamp = Int(Date().timeIntervalSince1970 * 1000)
    // print("Sending frame to AI for timestamp: \(timestamp)")
    poseLandmarkerService?.detectAsync(sampleBuffer: sampleBuffer, orientation: .up, timeStamps: timestamp)
  }
}

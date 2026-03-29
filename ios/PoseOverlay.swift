import UIKit
import MediaPipeTasksVision

/// A straight line.
struct Line {
  let from: CGPoint
  let to: CGPoint
}

/**
 This structure holds the display parameters for the overlay to be drawn on a pose landmarker object.
 */
struct PoseOverlay {
  let dots: [CGPoint]
  let lines: [Line]
}

/// Custom view to visualize the pose landmarks result on top of the input image.
class OverlayView: UIView {

  var poseOverlays: [PoseOverlay] = []
  private var contentImageSize: CGSize = CGSize.zero
  var imageContentMode: UIView.ContentMode = .scaleAspectFit
  private var orientation = UIDeviceOrientation.portrait
  private var edgeOffset: CGFloat = 0.0

  func draw(
    poseOverlays: [PoseOverlay],
    inBoundsOfContentImageOfSize imageSize: CGSize,
    edgeOffset: CGFloat = 0.0,
    imageContentMode: UIView.ContentMode) {
      self.contentImageSize = imageSize
      self.edgeOffset = edgeOffset
      self.poseOverlays = poseOverlays
      self.imageContentMode = imageContentMode
      orientation = UIDevice.current.orientation
      self.setNeedsDisplay()
    }

  func clear() {
    poseOverlays = []
    contentImageSize = CGSize.zero
    imageContentMode = .scaleAspectFit
    orientation = UIDevice.current.orientation
    edgeOffset = 0.0
    setNeedsDisplay()
  }

  override func draw(_ rect: CGRect) {
    for poseOverlay in poseOverlays {
      drawLines(poseOverlay.lines)
      drawDots(poseOverlay.dots)
    }
  }

  private func drawDots(_ dots: [CGPoint]) {
    for dot in dots {
      let dotRect = CGRect(
        x: CGFloat(dot.x) - 3.0,
        y: CGFloat(dot.y) - 3.0,
        width: 6.0,
        height: 6.0)
      let path = UIBezierPath(ovalIn: dotRect)
      UIColor.red.setFill()
      UIColor.white.setStroke()
      path.stroke()
      path.fill()
    }
  }

  private func drawLines(_ lines: [Line]) {
    let path = UIBezierPath()
    for line in lines {
      path.move(to: line.from)
      path.addLine(to: line.to)
    }
    path.lineWidth = 2.0
    UIColor.green.setStroke()
    path.stroke()
  }

  static func offsetsAndScaleFactor(
    forImageOfSize imageSize: CGSize,
    tobeDrawnInViewOfSize viewSize: CGSize,
    withContentMode contentMode: UIView.ContentMode)
  -> (xOffset: CGFloat, yOffset: CGFloat, scaleFactor: Double) {
    let widthScale = viewSize.width / imageSize.width
    let heightScale = viewSize.height / imageSize.height
    var scaleFactor = 0.0

    switch contentMode {
    case .scaleAspectFill:
      scaleFactor = max(widthScale, heightScale)
    case .scaleAspectFit:
      scaleFactor = min(widthScale, heightScale)
    default:
      scaleFactor = 1.0
    }

    let scaledSize = CGSize(
      width: imageSize.width * scaleFactor,
      height: imageSize.height * scaleFactor)
    let xOffset = (viewSize.width - scaledSize.width) / 2
    let yOffset = (viewSize.height - scaledSize.height) / 2

    return (xOffset, yOffset, scaleFactor)
  }
}

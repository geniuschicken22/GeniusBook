import MediaPlayer
import SwiftUI

/// Puts a real `MPVolumeView` into the window hierarchy.
///
/// Two reasons it must be *in the hierarchy and not hidden*:
///  1. iOS suppresses the system volume HUD while a visible MPVolumeView is on screen.
///  2. Its internal `UISlider` is how we write the system volume back to the baseline.
///
/// So it is 1×1pt and almost transparent rather than `isHidden = true`, which would defeat both.
struct VolumeViewBridge: UIViewRepresentable {
    let handler: VolumeButtonHandler

    func makeUIView(context: Context) -> MPVolumeView {
        let view = MPVolumeView(frame: CGRect(x: 0, y: 0, width: 1, height: 1))
        view.showsRouteButton = false
        view.alpha = 0.001
        view.isUserInteractionEnabled = false
        DispatchQueue.main.async { handler.attach(volumeView: view) }
        return view
    }

    func updateUIView(_ uiView: MPVolumeView, context: Context) {}
}

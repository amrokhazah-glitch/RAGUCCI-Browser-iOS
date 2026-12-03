import SwiftUI
import AVKit
import AVFoundation

struct PlayerRequest: Identifiable {
    let id = UUID()
    let url: URL
    let time: Double
    let referer: String?
}

// Native RAGUCCI player: plays HLS/MP4 with full Apple controls (scrub, speed, PiP, fullscreen).
// A Referer header is sent so hotlink-protected streams still play.
struct VideoPlayerView: UIViewControllerRepresentable {
    let request: PlayerRequest

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        try? AVAudioSession.sharedInstance().setActive(true)
        var options: [String: Any] = [:]
        if let ref = request.referer, !ref.isEmpty {
            options["AVURLAssetHTTPHeaderFieldsKey"] = ["Referer": ref]
        }
        let asset = AVURLAsset(url: request.url, options: options.isEmpty ? nil : options)
        let item = AVPlayerItem(asset: asset)
        let player = AVPlayer(playerItem: item)
        let vc = AVPlayerViewController()
        vc.player = player
        vc.allowsPictureInPicturePlayback = true
        vc.videoGravity = .resizeAspect
        if request.time > 1 {
            player.seek(to: CMTime(seconds: request.time, preferredTimescale: 1))
        }
        player.play()
        return vc
    }

    func updateUIViewController(_ vc: AVPlayerViewController, context: Context) {}
}

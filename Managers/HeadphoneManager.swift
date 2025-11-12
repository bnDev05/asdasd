
import Foundation
import AVKit
import MediaPlayer
import Combine

final class HeadphoneManager {
    static func isHeadphonesConnected() -> Bool {
        let route = AVAudioSession.sharedInstance().currentRoute
        return route.outputs.contains { output in
            output.portType == .headphones ||
            output.portType == .bluetoothA2DP ||
            output.portType == .bluetoothHFP ||
            output.portType == .bluetoothLE
        }
    }
}

final class AirPlayManager {
    static let shared = AirPlayManager()

    func presentAirPlayPicker() {
        let routePickerView = AVRoutePickerView()
        routePickerView.prioritizesVideoDevices = false

        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let rootVC = windowScene.windows.first?.rootViewController {
            let tempView = UIView(frame: .zero)
            rootVC.view.addSubview(tempView)
            tempView.addSubview(routePickerView)
            routePickerView.frame = .zero
            if let button = routePickerView.subviews.first(where: { $0 is UIButton }) as? UIButton {
                button.sendActions(for: .touchUpInside)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                tempView.removeFromSuperview()
            }
        }
    }
}

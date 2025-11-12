
import Foundation
import Combine
import AVKit
import SwiftUI

final class AddDeviceViewModel: ObservableObject {
    @Published var step: Int = 0
    @Published var showErrorAlert: Bool = false
    @Published var errorMessage: String?
    @Published var currentVolume: Float = AVAudioSession.sharedInstance().outputVolume
    @Published var isLeftBeingChecked: Bool = true
    @Published var initialVolumeInDB: Int = 5
    @Published var columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 5)
    @Published var selectedIconIndex: Int?
    @Published var deviceName: String = ""

    private var cancellables = Set<AnyCancellable>()
    var isAirPlayPresented = false

    init() {
        observeAudioRouteChanges()
        observeSceneActivation()
    }

    func onStepChanged() {
        if step == 2 { 
            startEarTest()
        }
    }

    func connectToAirPlay() {
        isAirPlayPresented = true
        AirPlayManager.shared.presentAirPlayPicker()
    }


    private func observeAudioRouteChanges() {
        NotificationCenter.default.publisher(for: AVAudioSession.routeChangeNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self = self else { return }
                if !self.isAirPlayPresented {
                    self.checkConnectionStatus()
                }
            }
            .store(in: &cancellables)
    }

    private func observeSceneActivation() {
        NotificationCenter.default.publisher(for: UIScene.didActivateNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self = self else { return }
                if self.isAirPlayPresented {
                    self.isAirPlayPresented = false
                    self.checkConnectionStatus()
                }
            }
            .store(in: &cancellables)
    }

    private func checkConnectionStatus() {
        if HeadphoneManager.isHeadphonesConnected() {
            if step == 0 { step += 1 }
        } else {
            if step == 0 { showErrorAlert = true }
        }
    }

    func checkVolumeAndProceed(currentVolume: Float) {
        if currentVolume >= 0.99 {
            AudioTestManager.shared.stopTone()
            withAnimation {
                step += 1
            }
        } else {
            errorMessage = "Please make sure your device volume\nis turned up to maximum for the experience.".localized
            showErrorAlert = true
        }
    }

    private func startEarTest() {
        stopTestTone()
        isLeftBeingChecked = true
        initialVolumeInDB = 5
        playTestTone()
    }

    func playTestTone() {
        let channel = isLeftBeingChecked ? "right" : "left"
        let normalizedVolume = Float(initialVolumeInDB) / 75.0
        AudioTestManager.shared.playTone(for: channel, volume: normalizedVolume)
    }

    func stopTestTone() {
        AudioTestManager.shared.stopTone()
    }

    func handleCantHear() {
        stopTestTone()

        if initialVolumeInDB < 75 {
            initialVolumeInDB += 5
            playTestTone()
        } else {
            if isLeftBeingChecked {
                isLeftBeingChecked = false
                initialVolumeInDB = 5
                playTestTone()
            } else {
                withAnimation { step += 1 }
            }
        }
    }

    func handleCanHear() {
        stopTestTone()
        if isLeftBeingChecked {
            isLeftBeingChecked = false
            initialVolumeInDB = 5
            playTestTone()
        } else {
            withAnimation { step += 1 }
        }
    }
    
    func isSaveEnabled() -> Bool {
        return (!deviceName.isEmpty && selectedIconIndex != nil)
    }
}

import SwiftUI
import Combine
import AVFoundation
import MediaPlayer

@MainActor
final class AsisstantViewModel: ObservableObject {
    @Published var isSuperBoost: Bool = false
    @Published var isNoiseReduction: Bool = false
    @Published var isConnected: Bool = false
    @Published var hasSubscribed: Bool = true
    @Published var isPhoneMic: Bool = false
    @Published var isHeadphoneMic: Bool = false

    @Published var connectedDevice: HeadphoneDevice?
    @Published var devices: [HeadphoneDevice] = []
    @Published var currentVolume: Float = AVAudioSession.sharedInstance().outputVolume
    @Published var showErrorAlert: Bool = false
    @Published var errorMessage: String?
    @Published var isAudioProcessingActive: Bool = false
    @Published var isLoading: Bool = false
    private var wasActiveBeforeBackground = false
    private let audioManager = AudioProcessingManager.shared

    private let manager = HeadphoneDataManager.shared
    private var cancellables = Set<AnyCancellable>()
    private var volumeView: MPVolumeView?
    
    init() {
        loadConnectedHeadphones()
        setupAudioSessionObservers()
        setupVolumeObserver()
        
        AudioProcessingManager.shared.$isProcessingActive
            .receive(on: DispatchQueue.main)
            .assign(to: &$isAudioProcessingActive)
        
        AudioProcessingManager.shared.$isPhoneMicEnabled
            .receive(on: DispatchQueue.main)
            .assign(to: &$isPhoneMic)
        
        AudioProcessingManager.shared.$isHeadphoneMicEnabled
            .receive(on: DispatchQueue.main)
            .assign(to: &$isHeadphoneMic)
        
        AudioProcessingManager.shared.$isSuperBoostEnabled
            .receive(on: DispatchQueue.main)
            .assign(to: &$isSuperBoost)
        
        AudioProcessingManager.shared.$isNoiseReductionEnabled
            .receive(on: DispatchQueue.main)
            .assign(to: &$isNoiseReduction)
    }
    
    private func setupVolumeObserver() {
        volumeView = MPVolumeView(frame: .zero)
        
        // Observe system volume changes
        NotificationCenter.default.publisher(for: Notification.Name.systemVolumeDidChange)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.currentVolume = AVAudioSession.sharedInstance().outputVolume
            }
            .store(in: &cancellables)
        
        currentVolume = AVAudioSession.sharedInstance().outputVolume
    }
    
    private func setupAudioSessionObservers() {
        NotificationCenter.default.publisher(for: AVAudioSession.routeChangeNotification)
            .sink { [weak self] notification in
                self?.handleRouteChange(notification: notification)
            }
            .store(in: &cancellables)
        
        NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)
            .sink { [weak self] notification in
                self?.handleInterruption(notification: notification)
            }
            .store(in: &cancellables)
    }
    
    private func handleRouteChange(notification: Notification) {
        guard let userInfo = notification.userInfo,
              let reasonValue = userInfo[AVAudioSessionRouteChangeReasonKey] as? UInt,
              let reason = AVAudioSession.RouteChangeReason(rawValue: reasonValue) else {
            return
        }
        
        switch reason {
        case .newDeviceAvailable:
            print("🎧 New audio device connected")
            loadConnectedHeadphones()
            
        case .oldDeviceUnavailable:
            print("🎧 Audio device disconnected")
            loadConnectedHeadphones()
            if !isConnected {
                AudioProcessingManager.shared.stopAudioEngine()
            }
            
        default:
            break
        }
    }
    
    private func handleInterruption(notification: Notification) {
        guard let userInfo = notification.userInfo,
              let typeValue = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: typeValue) else {
            return
        }
        
        switch type {
        case .began:
            print("⏸️ Audio interrupted")
            
        case .ended:
            print("▶️ Audio interruption ended")
            
        @unknown default:
            break
        }
    }
    
    func loadConnectedHeadphones() {
        let savedDevices = manager.fetchAllHeadphones()
        self.devices = savedDevices
        
        if HeadphoneManager.isHeadphonesConnected(),
           let currentID = AVAudioSession.sharedInstance().currentRoute.outputs.first?.uid,
           let matchedDevice = savedDevices.first(where: { $0.uniqueID == currentID }) {
            
            self.connectedDevice = matchedDevice
            self.isConnected = true
            print("✅ Connected device: \(matchedDevice.deviceName)")
        } else {
            self.isConnected = false
            self.connectedDevice = nil
            AudioProcessingManager.shared.stopAudioEngine()
            print("⚠️ No headphones connected")
        }
    }
    
    func selectMicrophone(usePhoneMic: Bool) {
        guard isConnected else {
            showErrorAlert = true
            errorMessage = "Please connect your headphones first."
            return
        }

        isLoading = true
        Task {
            if usePhoneMic {
                AudioProcessingManager.shared.togglePhoneMic()
            } else {
                AudioProcessingManager.shared.toggleHeadphoneMic()
            }
            try? await Task.sleep(nanoseconds: 50_000_000) // 0.5 sec artificial delay
            await MainActor.run { self.isLoading = false }
        }
    }

    func toggleSuperBoost() {
        guard isConnected else {
            showErrorAlert = true
            errorMessage = "Please connect your headphones first."
            return
        }

        isLoading = true
        Task {
            AudioProcessingManager.shared.toggleSuperBoost()
            try? await Task.sleep(nanoseconds: 10_000_000)
            await MainActor.run { self.isLoading = false }
        }
    }

    func toggleNoiseReduction() {
        guard isConnected else {
            showErrorAlert = true
            errorMessage = "Please connect your headphones first."
            return
        }

        isLoading = true
        Task {
            AudioProcessingManager.shared.toggleNoiseReduction()
            try? await Task.sleep(nanoseconds: 10_000_000)
            await MainActor.run { self.isLoading = false }
        }
    }
    
    func setSystemVolume(_ volume: Float) {
        if let volumeView = volumeView,
           let slider = volumeView.subviews.first(where: { $0 is UISlider }) as? UISlider {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.01) {
                slider.value = volume
            }
        }
    }
    
    func stopAudioProcessing() {
        print("🛑 Stopping audio - tab switched away from Assistant")
        AudioProcessingManager.shared.stopAll()
    }

    func resumeAudioSessionIfNeeded() {
        print("👁️ Assistant tab became active")
        // Don't automatically resume - user needs to manually re-enable features
    }

    func allowBackgroundAudio() {
        print("📱 App going to background while on Assistant tab")
        AudioProcessingManager.shared.configureForBackgroundMode()
    }
}

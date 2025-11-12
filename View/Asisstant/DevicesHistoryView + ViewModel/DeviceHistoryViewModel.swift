
import SwiftUI
import Combine
import AVFoundation
import CoreData

@MainActor
final class DeviceHistoryViewModel: ObservableObject {
    @Published var savedDevices: [HeadphoneDevice] = []
    @Published var selectedDevice: HeadphoneDevice?
    @Published var isDeviceConnected: Bool = false

    private var cancellables = Set<AnyCancellable>()
    private let context: NSManagedObjectContext

    init(context: NSManagedObjectContext = PersistenceController.shared.container.viewContext) {
        self.context = context
        fetchSavedDevices()
        observeAudioRoute()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.checkCurrentlyConnectedDevice()
        }
    }

    func fetchSavedDevices() {
        let request: NSFetchRequest<HeadphoneDevice> = HeadphoneDevice.fetchRequest()
        do {
            savedDevices = try context.fetch(request)
            checkCurrentlyConnectedDevice()
        } catch {
            print("⚠️ Failed to fetch saved devices: \(error.localizedDescription)")
        }
    }

    func checkCurrentlyConnectedDevice() {
        let currentRoute = AVAudioSession.sharedInstance().currentRoute
        guard let output = currentRoute.outputs.first else {
            isDeviceConnected = false
            selectedDevice = nil
            print("🚫 No output route detected")
            return
        }

        let id = output.uid.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        print("🔍 Checking connected device: \(id)")

        if let matched = savedDevices.first(where: {
            $0.uniqueID.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == id
        }) {
            selectedDevice = matched
            isDeviceConnected = true
            print("✅ Connected device detected: \(matched.deviceName)")
        } else {
            isDeviceConnected = false
            selectedDevice = nil
            print("⚠️ No matching saved device found for current route")
        }
    }

    private func observeAudioRoute() {
        NotificationCenter.default.publisher(for: AVAudioSession.routeChangeNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self = self else { return }
                self.fetchSavedDevices()
            }
            .store(in: &cancellables)
    }

    func selectDevice(_ device: HeadphoneDevice) {
        selectedDevice = device
        print("🎧 Selected device: \(device.deviceName)")
    }

    func connectSelectedDevice() {
        guard let selectedDevice else { return }
        print("🎧 Attempting to connect to: \(selectedDevice.deviceName)")
        AirPlayManager.shared.presentAirPlayPicker()
    }
}

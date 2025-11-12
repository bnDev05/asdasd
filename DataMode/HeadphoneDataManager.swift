
import Foundation
import CoreData
import AVFoundation

final class HeadphoneDataManager {
    static let shared = HeadphoneDataManager()
    private let context: NSManagedObjectContext

    private init() {
        context = PersistenceController.shared.container.viewContext
    }

    func saveOrUpdateHeadphone(uniqueID: String, name: String, iconName: String) {
        let fetchRequest: NSFetchRequest<HeadphoneDevice> = HeadphoneDevice.fetchRequest()
        fetchRequest.predicate = NSPredicate(format: "uniqueID == %@", uniqueID)

        do {
            let existing = try context.fetch(fetchRequest).first
            let headphone = existing ?? HeadphoneDevice(context: context)
            
            if existing == nil {
                headphone.id = UUID()
            }
            
            headphone.uniqueID = uniqueID
            headphone.deviceName = name
            headphone.iconName = iconName
            headphone.lastConnected = Date()
            headphone.isCurrentlyConnected = true

            try context.save()
        } catch {
            print("❌ Failed to save/update headphone: \(error)")
        }
    }

    func fetchAllHeadphones() -> [HeadphoneDevice] {
        let request: NSFetchRequest<HeadphoneDevice> = HeadphoneDevice.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "lastConnected", ascending: false)]

        do {
            return try context.fetch(request)
        } catch {
            print("❌ Failed to fetch headphones: \(error)")
            return []
        }
    }

    func setHeadphoneConnected(uniqueID: String, connected: Bool) {
        let request: NSFetchRequest<HeadphoneDevice> = HeadphoneDevice.fetchRequest()
        request.predicate = NSPredicate(format: "uniqueID == %@", uniqueID)

        do {
            if let device = try context.fetch(request).first {
                device.isCurrentlyConnected = connected
                try context.save()
            }
        } catch {
            print("❌ Failed to update headphone connection: \(error)")
        }
    }

    func deleteHeadphone(_ device: HeadphoneDevice) {
        context.delete(device)
        do {
            try context.save()
        } catch {
            print("❌ Failed to delete headphone: \(error)")
        }
    }

    func getCurrentHeadphoneInfo() -> (uniqueID: String, name: String)? {
        let session = AVAudioSession.sharedInstance()
        guard let output = session.currentRoute.outputs.first else { return nil }

        let uid = output.uid
        let name = output.portName

        return (uniqueID: uid, name: name)
    }
}


import Foundation
import CoreData

@objc(HeadphoneDevice)
final class HeadphoneDevice: NSManagedObject {
    @NSManaged var id: UUID
    @NSManaged var uniqueID: String
    @NSManaged var deviceName: String
    @NSManaged var iconName: String
    @NSManaged var lastConnected: Date
    @NSManaged var isCurrentlyConnected: Bool
}

extension HeadphoneDevice {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<HeadphoneDevice> {
        NSFetchRequest<HeadphoneDevice>(entityName: "HeadphoneDevice")
    }
}

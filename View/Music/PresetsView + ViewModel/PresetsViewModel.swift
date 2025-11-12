
import SwiftUI
import Combine

final class PresetsViewModel: ObservableObject {
    @Published var selectedIndex: Int = 0
    
    let presetsTexts: [String] = ["Custom", "Basic", "Acoustic", "Electric", "Latin", "Classical", "Pop", "Rock", "Bass"]
    
    let presetValues: [String: [String: Double]] = [
        "Basic": ["32": 0, "64": 0, "200": 0, "500": 0, "1k": 0, "4k": 0, "16k": 0],
        "Acoustic": ["32": -2, "64": -1, "200": 0, "500": 2, "1k": 3, "4k": 4, "16k": 5],
        "Electric": ["32": 4, "64": 3, "200": 2, "500": 0, "1k": -1, "4k": 2, "16k": 3],
        "Latin": ["32": -3, "64": 1, "200": 3, "500": 4, "1k": 2, "4k": -1, "16k": -3],
        "Classical": ["32": -2, "64": -1, "200": 0, "500": 1, "1k": 3, "4k": 5, "16k": 6],
        "Pop": ["32": -1, "64": 0, "200": 2, "500": 3, "1k": 2, "4k": 3, "16k": 2],
        "Rock": ["32": 3, "64": 2, "200": 1, "500": 0, "1k": 1, "4k": 3, "16k": 4],
        "Bass": ["32": 6, "64": 5, "200": 2, "500": -1, "1k": -2, "4k": -3, "16k": -4]
    ]
}

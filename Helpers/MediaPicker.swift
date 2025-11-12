import SwiftUI
import MediaPlayer

struct MediaPicker: UIViewControllerRepresentable {
    var onItemsPicked: ([MPMediaItem]) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> MPMediaPickerController {
        let picker = MPMediaPickerController(mediaTypes: .music)
        picker.allowsPickingMultipleItems = true
        picker.showsCloudItems = false
        picker.prompt = "Select songs to import".localized
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: MPMediaPickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    final class Coordinator: NSObject, MPMediaPickerControllerDelegate {
        let parent: MediaPicker
        
        init(parent: MediaPicker) {
            self.parent = parent
        }

        func mediaPicker(_ mediaPicker: MPMediaPickerController, didPickMediaItems mediaItemCollection: MPMediaItemCollection) {
            parent.onItemsPicked(mediaItemCollection.items)
            mediaPicker.dismiss(animated: true)
        }

        func mediaPickerDidCancel(_ mediaPicker: MPMediaPickerController) {
            mediaPicker.dismiss(animated: true)
        }
    }
}

extension MPMediaItem {
    var safeAssetURL: URL? {
        guard let url = value(forProperty: MPMediaItemPropertyAssetURL) as? URL else {
            return nil
        }
        
        if url.scheme == "ipod-library" {
            return url
        }
        
        return nil
    }
}

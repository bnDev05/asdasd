
import SwiftUI
import Combine
import AVFoundation

final class AllSongsViewModel: ObservableObject {
    @Published var allSongs: [Song] = []
    @Published var isLoading: Bool = false  

    private var cancellables = Set<AnyCancellable>()

    init() {
        SongsStore.shared.$songs
            .receive(on: DispatchQueue.main)
            .assign(to: &self.$allSongs)
    }

    func refresh() {
        SongsStore.shared.load()
        allSongs = SongsStore.shared.songs
    }

    func deleteSong(_ song: Song) {
        SongsStore.shared.delete(song)
        allSongs = SongsStore.shared.songs
    }

    func importSong(from url: URL) {
        isLoading = true
        DispatchQueue.global(qos: .userInitiated).async {
            let accessGranted = url.startAccessingSecurityScopedResource()
            defer { if accessGranted { url.stopAccessingSecurityScopedResource() } }

            do {
                _ = try SongsStore.shared.addSong(from: url)
                DispatchQueue.main.async {
                    self.refresh()
                    self.isLoading = false
                }
            } catch {
                DispatchQueue.main.async {
                    print("❌ File import error: \(error)")
                    self.isLoading = false
                }
            }
        }
    }
}

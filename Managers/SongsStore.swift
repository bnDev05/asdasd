
import Foundation
import SwiftUI
import AVFoundation
import Combine

struct Song: Identifiable, Codable, Equatable {
    let id: UUID
    var title: String
    var artist: String
    var filePath: String
    var artworkData: Data?

    var url: URL { URL(fileURLWithPath: filePath) }

    var artworkImage: Image {
        if let data = artworkData, let uiImage = UIImage(data: data) {
            return Image(uiImage: uiImage)
        } else {
            return Image(.appIcon0)
        }
    }
}


final class SongsStore: ObservableObject {
	static let shared = SongsStore()

	@Published private(set) var songs: [Song] = []

	private let storageURL: URL
	private let songsFolderURL: URL
    private let defaultsKey = "DefaultSongsAdded"

	private init() {
		let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
		songsFolderURL = docs.appendingPathComponent("Songs", isDirectory: true)
		storageURL = docs.appendingPathComponent("songs.json")
		try? FileManager.default.createDirectory(at: songsFolderURL, withIntermediateDirectories: true)
		load()
        if !UserDefaults.standard.bool(forKey: defaultsKey) {
            addDefaultSongsIfNeeded()
            UserDefaults.standard.set(true, forKey: defaultsKey)
        }
    }

    func load() {
        var userSongs: [Song] = []
        if let data = try? Data(contentsOf: storageURL),
           let decoded = try? JSONDecoder().decode([Song].self, from: data) {
            userSongs = decoded.filter { FileManager.default.fileExists(atPath: $0.filePath) }
        }



        songs = userSongs

        print("✅ Loaded \(songs.count) total songs ( bundled + \(userSongs.count) user)")
    }

    private func addDefaultSongsIfNeeded() {
        let defaultTitles = ["Jazz-Instrumental", "Motivational-Music"]
        let existingTitles = songs.map { $0.title }

        for title in defaultTitles where !existingTitles.contains(title) {
            if let url = Bundle.main.url(forResource: title, withExtension: "mp3") {
                let metadata = Self.extractMetadata(from: url)

                let song = Song(
                    id: UUID(),
                    title: metadata.title ?? title,
                    artist: metadata.artist ?? "Default Artist".localized,
                    filePath: url.path,
                    artworkData: metadata.artwork
                )

                songs.append(song)
                print("🎵 Added default song: \(title)")
            } else {
                print("⚠️ Missing default song file: \(title).mp3 in bundle")
            }
        }

        save()
    }

	private func save() {
		if let data = try? JSONEncoder().encode(songs) {
			try? data.write(to: storageURL, options: .atomic)
		}
	}

    @discardableResult
    func addSong(from sourceURL: URL, suggestedTitle: String? = nil, suggestedArtist: String? = nil) throws -> Song {
        let accessGranted = sourceURL.startAccessingSecurityScopedResource()
        defer { if accessGranted { sourceURL.stopAccessingSecurityScopedResource() } }

        let metadata = Self.extractMetadata(from: sourceURL)
        let title = suggestedTitle ?? metadata.title ?? sourceURL.deletingPathExtension().lastPathComponent
        let artist = suggestedArtist ?? metadata.artist ?? "Unknown"

        if let existing = songs.first(where: { $0.title == title && $0.artist == artist }) {
            print("⚠️ Song already exists, skipping import.")
            return existing
        }

        let ext = sourceURL.pathExtension
        let fileName = UUID().uuidString + (ext.isEmpty ? "" : ".\(ext)")
        let destURL = songsFolderURL.appendingPathComponent(fileName)

        try FileManager.default.copyItem(at: sourceURL, to: destURL)

        let attrs = try FileManager.default.attributesOfItem(atPath: destURL.path)
        if let size = attrs[.size] as? UInt64, size == 0 {
            throw NSError(domain: "SongsStore", code: -1, userInfo: [NSLocalizedDescriptionKey: "Copied file is empty"])
        }

        let song = Song(
            id: UUID(),
            title: title,
            artist: artist,
            filePath: destURL.path,
            artworkData: metadata.artwork
        )

        songs.insert(song, at: 0)
        save()
        return song
    }

	func delete(_ song: Song) {
		songs.removeAll { $0.id == song.id }
		try? FileManager.default.removeItem(atPath: song.filePath)
		save()
	}

    static func extractMetadata(from url: URL) -> (title: String?, artist: String?, artwork: Data?) {
        let asset = AVAsset(url: url)
        var title: String?
        var artist: String?
        var artwork: Data?

        for item in asset.commonMetadata {
            if item.commonKey == .commonKeyTitle {
                title = item.stringValue
            } else if item.commonKey == .commonKeyArtist {
                artist = item.stringValue
            } else if item.commonKey == .commonKeyArtwork, let data = item.dataValue {
                artwork = data
            }
        }

        return (title, artist, artwork)
    }
}



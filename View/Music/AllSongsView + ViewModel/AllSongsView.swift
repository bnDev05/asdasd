import SwiftUI
import UniformTypeIdentifiers
import MediaPlayer

struct AllSongsView: View {
    @StateObject private var viewModel = AllSongsViewModel()
    @Environment(\.dismiss) private var dismiss
    @State var isShowingFileImporter: Bool = false
    @State var isShowingMusicPicker: Bool = false
    @State private var isImporting: Bool = false
    @State private var importMessage: String = ""
    @State private var showImportAlert: Bool = false
    let needForInitialization: (() -> Void)?

    var body: some View {
        ZStack {
            back
            VStack {
                topView
                if viewModel.isLoading || isImporting {
                    VStack(spacing: 16) {
                        if isImporting {
                            VStack(spacing: 12) {
                                ProgressView()
                                    .scaleEffect(1.2)
                                Text("Importing songs...")
                                    .font(.figtree(.medium, size: 16))
                                    .foregroundColor(Color(hex: "#969DA3"))
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        } else {
                            ForEach(0..<5, id: \.self) { _ in
                                HStack(spacing: 12) {
                                    ShimmerView()
                                        .frame(width: 40, height: 40)
                                    VStack(alignment: .leading, spacing: 8) {
                                        ShimmerView().frame(width: 120, height: 16)
                                        ShimmerView().frame(width: 80, height: 14)
                                    }
                                    Spacer()
                                }
                                .padding(.horizontal)
                                Spacer()
                            }
                            .padding(.top, 40)
                        }
                    }
                } else if viewModel.allSongs.isEmpty {
                    emptyView
                        .padding(.bottom, 100)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(viewModel.allSongs) { song in
                                Button(action: {
                                    MusicSelectionBridge.shared.onSelect?(song)
                                    dismiss()
                                }) {
                                    songCell(songImage: song.artworkImage, name: song.title, singer: song.artist, song: song)
                                }
                                .buttonStyle(HapticButtonStyle())
                            }
                        }
                    }
                }
            }
        }
        .overlay(alignment: .bottom, content: {
            bottomButtons
                .padding(.horizontal)
                .padding(.bottom, 10)
        })
        .navigationBarBackButtonHidden()
        .fileImporter(isPresented: $isShowingFileImporter, allowedContentTypes: [.audio]) { result in
            switch result {
            case .success(let url):
                viewModel.importSong(from: url)

            case .failure(let err):
                print("❌ File importer failed: \(err)")
            }
        }
        .onAppear { viewModel.refresh() }
        .sheet(isPresented: $isShowingMusicPicker) {
            MediaPicker { items in
                handleAppleMusicImport(items: items)
            }
        }
        .alert("Import Complete", isPresented: $showImportAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(importMessage)
        }
    }
    
    private func handleAppleMusicImport(items: [MPMediaItem]) {
        guard !items.isEmpty else { return }
        
        isImporting = true
        
        AppleMusicImporter.importSongs(items) { successCount, failCount in
            isImporting = false
            viewModel.refresh()
            
            if successCount > 0 && failCount == 0 {
                importMessage = "Successfully imported \(successCount) song(s)"
            } else if successCount > 0 && failCount > 0 {
                importMessage = "Imported \(successCount) song(s)\n\(failCount) song(s) failed (may be streaming-only or DRM protected)"
            } else {
                importMessage = "Failed to import songs. Make sure they are downloaded to your device and not streaming-only."
            }
            
            showImportAlert = true
        }
    }
    
    private var back: some View {
        Color(hex: "#FBFDFF")
            .ignoresSafeArea()
    }
    
    private var topView: some View {
        HStack {
            Button {
                dismiss()
                if let needForInitialization {
                    needForInitialization()
                }
            } label: {
                Image(systemName: "chevron.left")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 15, height: 15, alignment: .center)
                    .foregroundStyle(Color(hex: "#969DA3"))
                    .fontWeight(.bold)
            }
            .buttonStyle(HapticButtonStyle())

            Spacer()
            
            Text("All Music".localized)
                .foregroundStyle(Color(hex: "#010A13"))
                .font(.figtree(.bold, size: 22))
                .padding(.trailing, 15)
            Spacer()
        }
        .padding(.horizontal)
    }
    
    private var emptyView: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(.noSongsIcon)
                .resizable()
                .scaledToFit()
                .frame(width: 86, height: 86, alignment: .center)
            
            Text("No songs yet".localized)
                .foregroundStyle(Color(hex: "#010A13"))
                .font(.figtree(.bold, size: 22))
            
            Text("Import music to start testing your \nheadphones".localized)
                .foregroundStyle(Color(hex: "#969DA3"))
                .font(.figtree(.medium, size: 16))
                .multilineTextAlignment(.center)
            Spacer()
        }
    }
    
    private var bottomButtons: some View {
        VStack {
            Button(action: {
                isShowingMusicPicker = true
            }) {
                ZStack {
                    LinearGradient.appBlueGradient
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .shadow(color: Color(hex: "#1977DD").opacity(0.25), radius: 10, x: 5, y: 5)
                    Text("Import from Apple Music".localized)
                        .foregroundStyle(.white)
                        .font(.figtree(.semibold, size: 18))
                }
                .frame(height: 62)
            }
            .buttonStyle(HapticButtonStyle())
            .disabled(isImporting)
            .opacity(isImporting ? 0.6 : 1.0)

            Button(action: {
                isShowingFileImporter = true
            }) {
                Text("Import from Files".localized)
                    .foregroundStyle(Color(hex: "#3795FB"))
                    .font(.figtree(.semibold, size: 18))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                    .foregroundColor(.blue)
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color(hex: "#3795FB"), lineWidth: 2).frame(height: 62))
                    .padding(.top, 10)
            }
            .buttonStyle(HapticButtonStyle())
            .disabled(isImporting)
            .opacity(isImporting ? 0.6 : 1.0)
        }
    }
    
    @ViewBuilder
    private func songCell(songImage: Image, name: String, singer: String, song: Song) -> some View {
        HStack(spacing: 12) {
            songImage
                .resizable()
                .scaledToFill()
                .frame(width: 40, height: 40, alignment: .center)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            
            VStack(alignment: .leading, spacing: 4) {
                Text(name)
                    .font(.figtree(.semibold, size: 18))
                    .foregroundStyle(Color(hex: "#010A13"))
                Text(singer)
                    .font(.figtree(.medium, size: 16))
                    .foregroundStyle(Color(hex: "#969DA3"))
            }
            .lineLimit(1)
            
            Spacer()
            Menu {
                Button {
                    viewModel.deleteSong(song)
                } label: {
                    Text("Delete".localized)
                        .foregroundStyle(Color(hex: "#010A13"))
                        .font(.figtree(.regular, size: 16))
                }
                .buttonStyle(HapticButtonStyle())

            } label: {
                Image(.songDeleteIcon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 22, height: 22, alignment: .center)
            }
        }
        .padding(.vertical, 18)
        .background(
            VStack {
                Spacer()
                Divider()
                    .frame(maxWidth: .infinity)
                    .background(Color(hex: "#DFE2E5"))
            }
        )
        .padding(.horizontal)
    }
}

#Preview {
    AllSongsView(needForInitialization: {})
}

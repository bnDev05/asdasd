
import SwiftUI
import AVFoundation

struct MusicView: View {
    @StateObject private var viewModel = MusicViewModel()
    @StateObject private var subscriptionManager = SubscriptionManager.shared
    @State private var isShowingAllSongs = false
    @State var isShowingSubscription = false
    
    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()
            
            VStack(spacing: 0) {
                HStack {
                    Text("Music".localized)
                        .font(.figtree(.bold, size: 28))
                        .foregroundStyle(Color(hex: "#010A13"))
                    
                    Spacer()
                    
                    if subscriptionManager.isSubscribed {
                        AirPlayRoutePicker {
                            viewModel.airplaySelected = false
                        }
                        .frame(width: 30, height: 30, alignment: .center)
                        .foregroundStyle(Color(hex: "#969DA3"))
                        .tint(Color(hex: "#969DA3"))
                        .onTapGesture {
                            viewModel.airplaySelected = true
                        }
                    } else {
                        Button {
                            NavigationManager.shared.push(OnboardingView(currentIndex: 4, isDismissAllowed: true))
                        } label: {
                            Image(.airplayIcon)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 30, height: 30, alignment: .center)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
                
                ScrollView {
                    VStack(spacing: 20) {
                        
                        EqualizerView(viewModel: viewModel)
                            .frame(height: 238)
                        
                        
                        MusicPlayerContent(viewModel: viewModel, hasMusic: $viewModel.hasMusic)
                    }
                }
            }
            
            if viewModel.airplaySelected {
                Color.black.opacity(0.5).ignoresSafeArea()
            }
        }
        .onDisappear {
            viewModel.pauseAudio()
        }
    }
}

struct MusicPlayerContent: View {
    @ObservedObject var viewModel: MusicViewModel
    @Binding var hasMusic: Bool
    
    var body: some View {
        VStack(spacing: 20) {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text(hasMusic ? (viewModel.selectedTrack ?? "Unknown song".localized) : "no_music".localized)
                        .font(.figtree(.semibold, size: 20))
                        .foregroundStyle(Color(hex: "#010A13"))
                    Text(hasMusic ? viewModel.trackSinger : "import_music_to_start".localized)
                        .font(.figtree(.medium, size: 16))
                        .foregroundColor(Color(hex: "#969DA3"))
                }
                .lineLimit(1)
                
                Spacer()
                
                if hasMusic {
                    Button {
                        NavigationManager.shared.push(AllSongsView(needForInitialization: {
                            viewModel.initializeFirstSongIfAvailable()
                        }))
                    } label: {
                        HStack(spacing: 5) {
                            Text("View All".localized)
                                .font(.figtree(.semibold, size: 16))
                            
                            Image(systemName: "chevron.down")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 15, height: 15, alignment: .center)
                        }
                        .foregroundStyle(Color(hex: "#3795FB"))
                    }
                    .buttonStyle(HapticButtonStyle())
                }
            }
            .padding(.horizontal)
            
            VStack(spacing: 4) {
                if hasMusic {
                    CustomMusicSlider(
                        progress: Binding(
                            get: {
                                guard viewModel.duration > 0 else { return 0 }
                                return (viewModel.currentTime / viewModel.duration) * 100
                            },
                            set: { _ in }
                        ),
                        onEditingChanged: { _ in },
                        onSeek: { percentage in
                            viewModel.seek(to: percentage)
                        }
                    )
                    .padding(.horizontal, 20)
                } else {
                    Capsule()
                        .foregroundStyle(Color(hex: "#DDE0E3"))
                        .frame(height: 4)
                        .padding(.horizontal)
                }
                
                
                HStack {
                    Text(viewModel.formatTime(viewModel.currentTime))
                    Spacer()
                    Text(viewModel.formatTime(viewModel.duration))
                }
                .foregroundColor(Color(hex: "#969DA3"))
                .font(.figtree(.medium, size: 14))
                .padding(.horizontal, 20)
            }
            
            
            if hasMusic {
                HStack(spacing: 26) {
                    Button(action: { viewModel.skipBackward() }) {
                        Image(.backwardMusicIcon)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 40, height: 40, alignment: .center)
                        
                    }
                    .buttonStyle(HapticButtonStyle())

                    Button(action: { viewModel.playPause() }) {
                        ZStack {
                            LinearGradient.appBlueGradient
                                .clipShape(Circle())
                                .frame(width: 70, height: 70, alignment: .center)
                                .shadow(color: Color(hex: "#1977DD").opacity(0.25), radius: 10, x: 5, y: 5)
                            Image(viewModel.isPlaying ? .pauseIcon : .resumeIcon)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 30, height: 30, alignment: .center)
                                .foregroundStyle(.white)
                            
                        }
                        
                    }
                    .buttonStyle(HapticButtonStyle())

                    Button(action: { viewModel.skipForward() }) {
                        Image(.forwardMusicIcon)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 40, height: 40, alignment: .center)
                    }
                    .buttonStyle(HapticButtonStyle())

                }
                Spacer()
                HStack(spacing: 12) {
                    Spacer()
                    Button(action: { viewModel.toggleAuto() }) {
                        HStack {
                            Image(.autoMusicIcon)
                                .renderingMode(.template)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 20, height: 20, alignment: .center)
                                .foregroundStyle(viewModel.isAutoEnabled ? Color(hex: "#3795FB") : .gray)
                            Text("Auto".localized)
                                .font(.figtree(.semibold, size: 16))
                                .foregroundStyle(viewModel.isAutoEnabled ? .black : .gray)
                                .frame(width: 80)
                            
                        }
                        .padding(.vertical, 12)
                        .padding(.horizontal, 22)
                        .overlay(RoundedRectangle(cornerRadius: 15).stroke(Color(hex: "#E1E8ED"), lineWidth: 2))
                    }
                    .buttonStyle(HapticButtonStyle())

                    Button(action: {
                        NavigationManager.shared.push(
                            PresetsView(currentPreset: $viewModel.currentPreset) { presetName, values in
                                viewModel.applyPreset(named: presetName, values: values)
                            }
                        )
                    }) {
                        HStack {
                            Image(.presentMusicIcon)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 20, height: 20, alignment: .center)
                            Text("Presets".localized)
                                .font(.figtree(.semibold, size: 16))
                                .frame(width: 80)
                                .lineLimit(1)
                        }
                        .padding(.vertical, 12)
                        .padding(.horizontal, 22)
                        .foregroundColor(.black)
                        .overlay(RoundedRectangle(cornerRadius: 15).stroke(Color(hex: "#E1E8ED"), lineWidth: 2))
                    }
                    .buttonStyle(HapticButtonStyle())

                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 80)
                Spacer()
            } else {
                VStack(spacing: 12) {
                    Spacer()

                    Button(action: {
                        NavigationManager.shared.push(AllSongsView(isShowingMusicPicker: true, needForInitialization: {
                            viewModel.initializeFirstSongIfAvailable()
                        }))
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

                    Button(action: {
                        NavigationManager.shared.push(AllSongsView(isShowingFileImporter: true, needForInitialization: {
                            viewModel.initializeFirstSongIfAvailable()
                        }))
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

                    Spacer()
                }
                .padding(.horizontal, 20)
            }
            
        }
        .padding(.top, 20)
        .padding(.bottom, 80)
        .onAppear {
            MusicSelectionBridge.shared.onSelect = { song in
                viewModel.load(url: song.url)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    viewModel.playPause()
                }
            }
        }
    }
}

struct EmptyMusicState: View {
    @Binding var isShowingSubscription: Bool
    @ObservedObject var viewModel: MusicViewModel
    
    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            
            VStack(spacing: 8) {
                Text("No music".localized)
                    .font(.headline)
                Text("Import music to start testing".localized)
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            
            VStack(spacing: 12) {
                Button(action: { viewModel.importMusic() }) {
                    Text("Import from Apple Music".localized)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                }
                .buttonStyle(HapticButtonStyle())

                Button(action: { viewModel.importMusic() }) {
                    Text("Import from Files".localized)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .foregroundColor(.blue)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.blue, lineWidth: 1))
                }
                .buttonStyle(HapticButtonStyle())

            }
            .padding(.horizontal, 20)
            
            Spacer()
        }
        .sheet(isPresented: $isShowingSubscription) {
            OnboardingView(currentIndex: 4, isDismissAllowed: true)
        }
    }
}

#Preview {
    NavigationView {
        MusicView()
    }
}

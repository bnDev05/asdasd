
import SwiftUI

struct RecordsHistoryView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = RecordsHistoryViewModel()
    var isRecorderBottom: Bool = false
    
    var body: some View {
        ZStack {
            back
            VStack {
                topView
                
                if isRecorderBottom {
                    VStack(spacing: 15) {
                        ForEach(viewModel.recordings.prefix(3)) { recording in
                            RecordCell(
                                recording: recording,
                                isSelected: viewModel.selectedRecording?.id == recording.id,
                                isPlaying: viewModel.isPlaying && viewModel.selectedRecording?.id == recording.id,
                                progress: viewModel.currentTime / max(viewModel.duration, 1),
                                duration: viewModel.duration,
                                onPlayPause: { viewModel.togglePlayback(for: recording) },
                                onSeek: { viewModel.seek(to: $0) },
                                onVolumeChange: { viewModel.setVolume($0) },
                                onDelete: { viewModel.deleteRecording(recording) }
                            )
                        }
                        if viewModel.recordings.count > 3 {
                            Button("View All".localized) {
                                NavigationManager.shared.present(RecordsHistoryView(isRecorderBottom: false), isFullScreenCover: false, isCrossDissolve: true)
                            }
                            .buttonStyle(HapticButtonStyle())

                            .foregroundColor(Color(hex: "#3795FB"))
                            .font(.figtree(.semibold, size: 16))
                        }
                        Spacer()
                    }
                } else {
                    ScrollView {
                        VStack(spacing: 15) {
                        ForEach(viewModel.recordings) { recording in
                            RecordCell(
                                recording: recording,
                                isSelected: viewModel.selectedRecording?.id == recording.id,
                                isPlaying: viewModel.isPlaying && viewModel.selectedRecording?.id == recording.id,
                                progress: viewModel.currentTime / max(viewModel.duration, 1),
                                duration: viewModel.duration,
                                onPlayPause: { viewModel.togglePlayback(for: recording) },
                                onSeek: { viewModel.seek(to: $0) },
                                onVolumeChange: { viewModel.setVolume($0) },
                                onDelete: { viewModel.deleteRecording(recording) }
                            )
                        }
                        }
                    }
                }
            }
            .padding(.horizontal)
        }
        .onAppear {
            viewModel.loadRecordings()
        }
    }
    
    private var back: some View {
        Color(hex: "#FBFDFF")
            .ignoresSafeArea()
    }
    
    private var topView: some View {
        VStack {
            if !isRecorderBottom {
                Capsule()
                    .foregroundStyle(.gray.opacity(0.6))
                    .frame(width: 50, height: 6, alignment: .center)
                    .padding(.top, 8)
            }
            HStack {
                if !isRecorderBottom {
                    Button {
                        viewModel.shuffleRecordings()
                    } label: {
                        Image(.shuffleRecordsIcon)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 24, height: 24, alignment: .center)
                    }
                    .buttonStyle(HapticButtonStyle())
                    Spacer()
                }

                Text("Records".localized)
                    .foregroundStyle(Color(hex: "#010A13"))
                    .font(.figtree(.bold, size: 22))
                Spacer()
                Button {
                    if isRecorderBottom {
                        NavigationManager.shared.present(RecordsHistoryView(isRecorderBottom: false), isFullScreenCover: false, isCrossDissolve: true)
                    } else {
                        dismiss()
                    }
                } label: {
                    Image(systemName: isRecorderBottom ? "chevron.right" : "xmark")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 15, height: 15, alignment: .center)
                        .foregroundStyle(Color(hex: "#969DA3"))
                }
                .buttonStyle(HapticButtonStyle())

            }
            .padding(.horizontal)
            .padding(.top, 10)
        }
    }
}

struct RecordCell: View {
    let recording: Recording
    let isSelected: Bool
    let isPlaying: Bool
    let progress: Double
    let duration: TimeInterval
    let onPlayPause: () -> Void
    let onSeek: (Double) -> Void
    let onVolumeChange: (Float) -> Void
    let onDelete: () -> Void
    
    @State private var volume: Float = 0.5
    @State private var isShowingDeleteAlert = false
    
    var body: some View {
        VStack {
            HStack(alignment: .top) {
                Button {
                    onPlayPause()
                } label: {
                    ZStack {
                        LinearGradient.appBlueGradient
                            .frame(width: 40, height: 40, alignment: .center)
                            .clipShape(Circle())
                        Image(isPlaying ? .pauseIcon : .resumeIcon)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 24, height: 24, alignment: .center)
                    }
                }
                .buttonStyle(HapticButtonStyle())

                VStack(alignment: .leading) {
                    Text(recording.name)
                        .font(.figtree(.bold, size: 18))
                        .foregroundStyle(Color(hex: "#010A13"))
                    
                    Text(formatDateForDisplay(recording.createdAt))
                        .font(.figtree(.medium, size: 16))
                        .foregroundStyle(Color(hex: "#969DA3"))
                }
                
                Spacer()
                
                VStack {
                    Menu {
                        Button {
                            isShowingDeleteAlert = true
                        } label: {
                            HStack {
                                Text("Delete".localized)
                                    .foregroundStyle(Color(hex: "#FF383C"))
                                    .font(.figtree(.medium, size: 17))
                                Image(.deleteRecordingIcon)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 20, height: 20, alignment: .center)
                            }
                        }
                        .buttonStyle(HapticButtonStyle())

                    } label: {
                        Button {
                            
                        } label: {
                            Image(.songDeleteIcon)
                                .renderingMode(.template)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 22, height: 22, alignment: .center)
                                .foregroundStyle(Color(hex: "#010A13"))
                        }
                        .buttonStyle(HapticButtonStyle())
                    }
                    
                    if !isSelected {
                        Text(formatDuration(max(duration, recording.duration)))
                            .foregroundStyle(Color(hex: "#969DA3"))
                            .font(.figtree(.medium, size: 14))
                    }
                }
            }
            
            if isSelected {
                HStack {
                    Text("Volume".localized)
                        .font(.figtree(.medium, size: 16))
                        .foregroundStyle(Color(hex: "#969DA3"))
                    Spacer()
                    Text("\(Int(volume * 100))%")
                        .foregroundStyle(Color(hex: "#010A13"))
                        .font(.figtree(.bold, size: 16))
                }
                
                HStack(spacing: 4) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            HStack(spacing: 4) {
                                ForEach(0..<32, id: \.self) { index in
                                    RoundedRectangle(cornerRadius: 2)
                                        .fill(index < Int(volume * 32) ? Color(hex: "#3795FB") : Color(hex: "#DDE0E3"))
                                        .frame(height: 8)
                                }
                            }
                            .contentShape(Rectangle()) 
                            .gesture(
                                DragGesture(minimumDistance: 0)
                                    .onChanged { value in
                                        let x = max(0, min(value.location.x, geo.size.width))
                                        let newVolume = Float(x / geo.size.width)
                                        volume = newVolume
                                        onVolumeChange(newVolume)
                                    }
                            )
                        }
                    }
                    .frame(height: 8)
                }
                
                CustomMusicSlider(progress: Binding(
                    get: { progress * 100 },
                    set: { onSeek($0 / 100) }
                )) { changed in
                    
                }
                
                HStack {
                    Text(formatTime(progress * max(duration, recording.duration)))
                    Spacer()
                    Text(formatDuration(max(duration, recording.duration)))
                }
                .foregroundStyle(Color(hex: "#969DA3"))
                .font(.figtree(.medium, size: 14))
            }
        }
        .padding()
        .overlay {
            RoundedRectangle(cornerRadius: 22)
                .stroke(Color(hex: "#DFE2E5"), lineWidth: 1)
        }
        .alert("Delete Recording".localized, isPresented: $isShowingDeleteAlert) {
            Button("Cancel", role: .cancel) { }
                .buttonStyle(HapticButtonStyle())

            Button("Delete", role: .destructive) {
                onDelete()
            }
            .buttonStyle(HapticButtonStyle())

        } message: {
            Text("Are you sure you want to delete this recording?".localized)
        }
    }
    
    func formatDateForDisplay(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        formatter.doesRelativeDateFormatting = true 
        formatter.dateStyle = .medium
        formatter.timeStyle = .short

        return formatter.string(from: date)
    }
    
    func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
    
    func formatTime(_ time: TimeInterval) -> String {
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

#Preview {
    RecordsHistoryView()
}

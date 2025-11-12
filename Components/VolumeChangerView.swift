import SwiftUI
import AVFoundation
import MediaPlayer

struct VolumeChangerView: View {
    @Binding var volume: Float
    private let barCount = 6
    private let barCornerRadius: CGFloat = 22
    var width: CGFloat = 88
    var height: CGFloat = 39.6
    
    @State private var volumeView = MPVolumeView(frame: .zero)
    @State private var stopSoundWorkItem: DispatchWorkItem?
    
    var body: some View {
        VStack(spacing: 12) {
            
            Text("\(Int(volume * 100))%")
                .font(.figtree(.bold, size: 22))
                .foregroundColor(Color(hex: "#010A13"))
            
            VStack(spacing: 4.4) {
                ForEach((0..<barCount).reversed(), id: \.self) { index in
                    RoundedRectangle(cornerRadius: 0)
                        .fill(index < Int(volume * Float(barCount))
                              ? Color(hex: "#3795FB")
                              : Color(hex: "#DDE0E3"))
                        .frame(width: width, height: height)
                        .animation(.easeInOut(duration: 0.15), value: volume)
                }
            }
            .gesture(dragGesture)
            .clipShape(RoundedRectangle(cornerRadius: barCornerRadius))
            
            Text("Volume".localized)
                .font(.figtree(.semibold, size: 18))
                .foregroundColor(Color(hex: "#969DA3"))
        }
        .onAppear {
            setupAudioSession()
            observeSystemVolume()
        }
        .onDisappear {
            stopObservingVolume()
            AudioTestManager.shared.stopTone()
        }
    }
}

extension VolumeChangerView {
    
    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let totalHeight = CGFloat(barCount) * height + CGFloat(barCount - 1) * 4.4
                let yPosition = totalHeight - value.location.y
                let index = Int((yPosition / totalHeight) * CGFloat(barCount))
                let clampedIndex = max(0, min(barCount - 1, index))
                setVolumeByBarIndex(clampedIndex)
            }
    }
    
    private func setVolumeByBarIndex(_ index: Int) {
        let normalizedIndex = Float(index + 1)
        let newVolume = normalizedIndex / Float(barCount)
        
        withAnimation(.easeInOut(duration: 0.2)) {
            volume = newVolume
        }
        
        stopSoundWorkItem?.cancel()
        

        let workItem = DispatchWorkItem {
            AudioTestManager.shared.stopTone()
        }
        stopSoundWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2, execute: workItem)
        
        MPVolumeView.setVolume(newVolume)
    }
    
    private func setupAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true, options: [])
            
            if let rootView = UIApplication.shared.connectedScenes
                .compactMap({ ($0 as? UIWindowScene)?.keyWindow })
                .first {
                volumeView.isHidden = true
                rootView.addSubview(volumeView)
            }
        } catch {
            print("Error setting up audio session: \(error)")
        }
    }
    
    private func observeSystemVolume() {
        NotificationCenter.default.addObserver(
            forName: .systemVolumeDidChange,
            object: nil,
            queue: .main
        ) { _ in updateVolume() }
        
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.routeChangeNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { _ in updateVolume() }
    }
    
    private func stopObservingVolume() {
        NotificationCenter.default.removeObserver(self)
    }
    
    private func updateVolume() {
        let current = AVAudioSession.sharedInstance().outputVolume
        withAnimation(.easeInOut(duration: 0.1)) {
            volume = current
        }
    }
}

extension MPVolumeView {
    static func setVolume(_ volume: Float) {
        let view = MPVolumeView()
        if let slider = view.subviews.first(where: { $0 is UISlider }) as? UISlider {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.01) {
                slider.value = volume
            }
        }
    }
}

#Preview {
    VolumeChangerView(volume: .constant(0.5))
        .padding()
        .background(Color.white)
}

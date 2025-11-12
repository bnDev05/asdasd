import SwiftUI

struct CustomMusicSlider: View {
    @Binding var progress: Double
    var onEditingChanged: ((Bool) -> Void)? = nil
    var onSeek: ((Double) -> Void)? = nil
    
    @State private var isDragging = false
    @State private var tempProgress: Double = 0
    
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                
                Capsule()
                    .fill(Color(hex: "#DDE0E3"))
                    .frame(height: 4)
                
                Capsule()
                    .fill(Color(hex: "#3795FB"))
                    .frame(width: CGFloat((isDragging ? tempProgress : progress) / 100) * geo.size.width, height: 4)
                    .animation(.easeOut(duration: 0.1), value: isDragging ? tempProgress : progress)
                
                Circle()
                    .fill(Color.white)
                    .shadow(color: .black.opacity(0.2), radius: 2, x: 0, y: 1)
                    .frame(width: 16, height: 16)
                    .offset(x: CGFloat((isDragging ? tempProgress : progress) / 100) * geo.size.width - 8)
                    .animation(.easeOut(duration: 0.1), value: isDragging ? tempProgress : progress)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        if !isDragging {
                            isDragging = true
                            onEditingChanged?(true)
                        }
                        
                        let location = drag.location.x
                        let clamped = min(max(0, location), geo.size.width)
                        let ratio = clamped / geo.size.width
                        tempProgress = ratio * 100
                    }
                    .onEnded { _ in
                        isDragging = false
                        onEditingChanged?(false)
                        
                        onSeek?(tempProgress)
                        progress = tempProgress
                    }
            )
        }
        .frame(height: 24)
    }
}

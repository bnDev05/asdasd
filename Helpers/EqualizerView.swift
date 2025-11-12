
import SwiftUI

struct EqualizerView: View {
    @ObservedObject var viewModel: MusicViewModel
    
    let frequencies = ["Auto", "32", "64", "200", "500", "1k", "4k", "16k"]
    
    var body: some View {
        VStack(spacing: 16) {
            RoundedRectangle(cornerRadius: 24)
                .fill(Color(hex: "#FBFDFF"))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color(hex: "#DFE2E5"), lineWidth: 1)
                )
                .overlay(contentLayer)
                .padding(.horizontal)
        }
        .background(Color(hex: "FBFDFF"))
    }
    
    private var contentLayer: some View {
        HStack(alignment: .bottom) {
            Spacer()
            ForEach(frequencies, id: \.self) { freq in
                if freq == "Auto" {
                    AutoGainSlider(isEnabled: $viewModel.isAutoEnabled, value: $viewModel.autoGain, onChange: { newVal in
                        viewModel.applyAutoGain(newVal)
                    }, onToggle: {
                        viewModel.toggleAuto()
                    })
                    .frame(height: 147)
                    .padding(.vertical, 16)

                } else {
                    VStack(spacing: 4) {
                        Text(String(format: "%.2f", viewModel.equalizerValues[freq] ?? 0))
                            .font(.figtree(.medium, size: 11))
                            .foregroundColor(Color(hex: "#969DA3"))
                        
                        EqualizerSlider(
                            value: Binding(
                                get: { viewModel.equalizerValues[freq] ?? 0 },
                                set: { viewModel.updateEqualizerValue(for: freq, to: $0) }
                            )
                        )
                        .frame(height: 147)
                        
                        Text(freq)
                            .font(.figtree(.medium, size: 12))
                            .foregroundColor(Color(hex: "#969DA3"))
                    }
                }
                Spacer()
            }
        }
        .padding(.vertical, 16)
        .padding(.horizontal, 12)
    }
}

struct EqualizerSlider: View {
    @Binding var value: Double
    
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                Capsule()
                    .fill(Color(hex: "#DDE0E3"))
                    .frame(width: 6)
                    .frame(maxHeight: .infinity)
                
                Capsule()
                    .fill(
                        Color(hex: "#3795FB")
                    )
                    .frame(width: 6, height: CGFloat((value + 12) / 24) * geo.size.height)
                
                Circle()
                    .fill(Color.white)
                    .shadow(color: .black.opacity(0.15), radius: 1, x: 0, y: 1)
                    .frame(width: 16, height: 16)
                    .offset(y: -CGFloat((value + 12) / 24) * geo.size.height + 7)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        let ratio = max(0, min(1, 1 - drag.location.y / geo.size.height))
                        value = Double(ratio * 24 - 12)
                    }
            )
        }
    }
}

private struct AutoGainSlider: View {
    @Binding var isEnabled: Bool
    @Binding var value: Double
    var onChange: (Double) -> Void
    var onToggle: () -> Void

    private let minVisibleHeight: CGFloat = 14

    var body: some View {
        VStack(spacing: 6) {
            GeometryReader { geo in
                ZStack(alignment: .bottom) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(.clear)
                        .frame(width: 24)

                    ZStack(alignment: .top) {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(
                                isEnabled ?
                                LinearGradient(
                                    gradient: Gradient(colors: [
                                        Color(hex: "#33BEFA"),
                                        Color(hex: "#3795FB")
                                    ]),
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                                : LinearGradient(
                                    gradient: Gradient(colors: [Color(hex: "#969DA3")]),
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )

                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.white)
                            .frame(width: 16, height: 6)
                            .shadow(color: .black.opacity(0.15), radius: 1, x: 0, y: 1)
                            .padding(.top, 4)
                    }
                    .frame(
                        width: 24,
                        height: max(minVisibleHeight, CGFloat((value + 12) / 24) * (geo.size.height - 12)),
                        alignment: .bottom
                    )
                    .animation(.easeOut(duration: 0.1), value: value)
                }
                .frame(width: 24)
                .frame(height: UIScreen.main.bounds.height * 0.23)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { drag in
                            guard isEnabled else { return }
                            let ratio = max(0, min(1, 1 - drag.location.y / geo.size.height))
                            value = Double(ratio * 24 - 12)
                            onChange(value)
                        }
                )
                .onTapGesture {
                    onToggle()
                }
            }
            .frame(width: 24, height: UIScreen.main.bounds.height * 0.23)

            Text("Auto")
                .font(.figtree(.medium, size: 12))
                .foregroundColor(isEnabled ? Color(hex: "#3795FB") : Color(hex: "#969DA3"))
        }
        .padding(.bottom, 30)
    }
}



#Preview {
    EqualizerView(viewModel: MusicViewModel())
        .frame(height: 220)
        .background(Color(hex: "#F8FAFC"))
}

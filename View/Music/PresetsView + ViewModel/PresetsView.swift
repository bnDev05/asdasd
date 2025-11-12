
import SwiftUI

struct PresetsView: View {
    @StateObject private var viewModel = PresetsViewModel()
    @Environment(\.dismiss) private var dismiss
    @Binding var currentPreset: String
    var onSelectPreset: ((String, [String: Double]) -> Void)? 

    var body: some View {
        ZStack {
            back
            VStack(spacing: 20) {
                topView
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(0..<viewModel.presetsTexts.count, id: \.self) { i in
                            presetCell(index: i, text: viewModel.presetsTexts[i])
                        }
                    }
                }
            }
        }
        .navigationBarBackButtonHidden()
    }
    
    private var back: some View {
        Color(hex: "#FBFDFF")
            .ignoresSafeArea()
    }
    
    private var topView: some View {
        HStack {
            Button {
                dismiss()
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
            
            Text("Presets".localized)
                .foregroundStyle(Color(hex: "#010A13"))
                .font(.figtree(.bold, size: 22))
                .padding(.trailing, 15)
            Spacer()
        }
        .padding(.horizontal)
    }
    
    @ViewBuilder
    private func presetCell(index: Int, text: String) -> some View {
        Button {
            viewModel.selectedIndex = index
            let name = viewModel.presetsTexts[index]
            currentPreset = name
            
            let presetValues = viewModel.presetValues[name] ?? [:]
            onSelectPreset?(name, presetValues)
            dismiss()
        } label: {
            HStack(spacing: 12) {
                Image("presetsIcon\(index)")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 26, height: 26, alignment: .center)
                Text(viewModel.presetsTexts[index].localized)
                    .foregroundStyle(Color(hex: "#010A13"))
                    .font(.figtree(.semibold, size: 18))
                Spacer()
                if currentPreset == text {
                    Image(systemName: "checkmark")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 15, height: 15, alignment: .center)
                        .foregroundStyle(Color(hex: "#3795FB"))
                        .fontWeight(.bold)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 26)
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
            .contentShape(Rectangle())
        }
        .buttonStyle(HapticButtonStyle())
    }
}

#Preview {
    PresetsView(currentPreset: .constant("Custom"))
}

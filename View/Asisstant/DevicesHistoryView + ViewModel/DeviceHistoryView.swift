
import SwiftUI

struct DeviceHistoryView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = DeviceHistoryViewModel()
    
    var body: some View {
        ZStack {
            back
            VStack(spacing: 20) {
                topView
                content
                Spacer()
            }
        }
        .overlay(alignment: .bottom) {
            connectDeviceButton
        }
        .navigationBarBackButtonHidden()
        .onAppear {
            viewModel.fetchSavedDevices()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                viewModel.checkCurrentlyConnectedDevice()
            }
        }
    }
    
    private var back: some View {
        Color(hex: "#FBFDFF")
            .ignoresSafeArea()
    }
    
    private var topView: some View {
        HStack(spacing: 0) {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 15, height: 15)
                    .foregroundStyle(Color(hex: "#969DA3"))
            }
            .buttonStyle(HapticButtonStyle())

            Spacer()
            Text("Devices".localized)
                .foregroundStyle(Color(hex: "#010A13"))
                .font(.figtree(.bold, size: 22))
                .padding(.trailing, 22)
            Spacer()
        }
        .padding(.horizontal)
    }
    
    private var content: some View {
        ScrollView {
            VStack(spacing: 10) {
                ForEach(viewModel.savedDevices, id: \.objectID) { device in
                    cell(
                        isSelected: viewModel.selectedDevice == device,
                        name: device.deviceName,
                        icon: device.iconName
                    )
                    .onTapGesture {
                        viewModel.selectDevice(device)
                    }
                }
            }
            .padding(.horizontal)
        }
    }
    
    private func cell(isSelected: Bool, name: String, icon: String) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20)
                .foregroundStyle(Color(hex: "#FBFDFF"))
                .overlay {
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color(hex: "#DFE2E5"), lineWidth: 1)
                }
            
            HStack(spacing: 12) {
                Image(icon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 30, height: 30)
                Text(name)
                    .font(.figtree(.semibold, size: 18))
                    .foregroundStyle(Color(hex: "#010A13"))
                Spacer()
                
                ZStack {
                    Circle().foregroundStyle(Color(hex: "#3795FB"))
                    Circle()
                        .foregroundStyle(Color(hex: "#FBFDFF"))
                        .frame(width: 22.5, height: 22.5)
                    if isSelected {
                        Circle()
                            .foregroundStyle(Color(hex: "#3795FB"))
                            .frame(width: 16, height: 16)
                    }
                }
                .frame(width: 26, height: 26)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 17)
        }
    }
    
    private var connectDeviceButton: some View {
        Button {
            viewModel.connectSelectedDevice()
        } label: {
            ZStack {
                LinearGradient.appBlueGradient
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .shadow(color: Color(hex: "#1977DD").opacity(0.25), radius: 10, x: 5, y: 5)
                Text(viewModel.isDeviceConnected ? "Connected".localized : "Connect Device".localized)
                    .foregroundStyle(.white)
                    .font(.figtree(.bold, size: 18))
            }
            .frame(height: 62)
            .padding(.horizontal)
            .padding(.bottom, 10)
        }
        .buttonStyle(HapticButtonStyle())
        .disabled(viewModel.selectedDevice == nil)
        .opacity(viewModel.selectedDevice == nil ? 0.6 : 1)
    }
}

#Preview {
    DeviceHistoryView()
}

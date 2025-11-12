
import SwiftUI

struct AddDeviceView: View {
    @StateObject private var viewModel = AddDeviceViewModel()
    var isAddItem = false
    
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            back
            VStack(spacing: 20) {
                topView
                progressView
                switch viewModel.step {
                case 0:
                    initialStepView
                case 1:
                    setVolumeMaxView
                case 2:
                    testDeviceAudio
                case 3:
                    saveDeviceView
                        .onAppear {
                            viewModel.stopTestTone()
                            AudioTestManager.shared.stopTone()
                        }
                default:
                    Spacer()
                }
            }
            .padding(.bottom, 10)
            
            if viewModel.showErrorAlert || viewModel.isAirPlayPresented {
                Color.black.opacity(0.5).ignoresSafeArea()
            }
        }
        .onChange(of: viewModel.step) { _ in
            viewModel.onStepChanged()
        }
        .onAppear {
            viewModel.onStepChanged()
        }
        .onDisappear {
            viewModel.stopTestTone()
            AudioTestManager.shared.stopTone()
        }
        .navigationBarBackButtonHidden()
        .alert("Error".localized,
               isPresented: $viewModel.showErrorAlert) {
            Button("OK") {
                if let _ = viewModel.errorMessage {
                    AudioTestManager.shared.stopTone()
                } else {
                    viewModel.step = 0
                }
            }
            .buttonStyle(HapticButtonStyle())
        } message: {
            if let message = viewModel.errorMessage {
                Text(message)
            } else {
                Text("We couldn’t detect your headphones.\nPlease make sure they’re connected and try again.".localized)
            }
        }
    }

    private var back: some View {
        Color(hex: "#FBFDFF").ignoresSafeArea()
    }

    private var topView: some View {
        HStack(spacing: 0) {
            if isAddItem {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 15, height: 15)
                        .foregroundStyle(Color(hex: "#969DA3"))
                        .fontWeight(.bold)
                }
                .buttonStyle(HapticButtonStyle())

            }
            Spacer()
            Text("Step \(viewModel.step + 1)/4".localized)
                .foregroundStyle(Color(hex: "#010A13"))
                .font(.figtree(.bold, size: 22))
                .padding(.leading)
            Spacer()
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 15, height: 15)
                    .foregroundStyle(Color(hex: "#969DA3"))
                    .fontWeight(.bold)
            }
            .buttonStyle(HapticButtonStyle())
        }
        .padding(.horizontal)
    }

    private var progressView: some View {
        HStack(spacing: 6) {
            ForEach(0..<4, id: \.self) { i in
                Capsule()
                    .frame(width: 40, height: 7)
                    .foregroundStyle((i <= viewModel.step)
                                     ? Color(hex: "#3795FB")
                                     : Color(hex: "#DDE0E3"))
            }
        }
    }

    private var initialStepView: some View {
        VStack(spacing: 6) {
            Spacer()
            Image(.connectDeviceEmptyIcon)
                .resizable()
                .scaledToFit()
                .frame(width: 110, height: 110)
            Text("Connect to your Device".localized)
                .foregroundStyle(Color(hex: "#010A13"))
                .font(.figtree(.bold, size: 22))
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            Text("You must connect your headphones \nto take the test".localized)
                .foregroundStyle(Color(hex: "#969DA3"))
                .font(.figtree(.semibold, size: 16))
                .padding(.top, 4)
                .padding(.horizontal)
                .multilineTextAlignment(.center)
            
            Spacer()
            Button {
                viewModel.connectToAirPlay()
            } label: {
                ZStack {
                    LinearGradient.appBlueGradient
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .shadow(color: Color(hex: "#1977DD").opacity(0.25),
                                radius: 10, x: 5, y: 5)
                    Text("Connect to AirPlay".localized)
                        .foregroundStyle(.white)
                        .font(.figtree(.semibold, size: 18))
                }
                .frame(height: 62)
                .padding(.horizontal)
                .padding(.top, 29)
            }
            .buttonStyle(HapticButtonStyle())
        }
        .multilineTextAlignment(.center)
    }
    
    private var setVolumeMaxView: some View {
        VStack(spacing: 6) {
            Image(.setVolumeMaxIcon)
                .resizable()
                .scaledToFit()
                .frame(width: 110, height: 110)
                .padding(.top, -20)
            Text("Set Volume to Maximum".localized)
                .foregroundStyle(Color(hex: "#010A13"))
                .font(.figtree(.bold, size: 22))
            Text("For accurate hearing test results, \nturn your device volume all the way up".localized)
                .foregroundStyle(Color(hex: "#969DA3"))
                .font(.figtree(.semibold, size: 16))
                .padding(.top, 4)
            Spacer()
            VolumeChangerView(volume: $viewModel.currentVolume, width: UIScreen.main.bounds.height / 12, height: UIScreen.main.bounds.height / 25)
                .onAppear {
                    AudioTestManager.shared.playTone(volume: viewModel.currentVolume)
                }
                .onDisappear {
                    AudioTestManager.shared.stopTone()
                }
            Spacer()
            Button {
                viewModel.checkVolumeAndProceed(currentVolume: viewModel.currentVolume)
            } label: {
                ZStack {
                    LinearGradient.appBlueGradient
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .shadow(color: Color(hex: "#1977DD").opacity(0.25),
                                radius: 10, x: 5, y: 5)
                    Text("Continue".localized)
                        .foregroundStyle(.white)
                        .font(.figtree(.semibold, size: 18))
                }
                .frame(height: 62)
                .padding(.horizontal)
                .padding(.top, 29)
            }
            .buttonStyle(HapticButtonStyle())
        }
        .multilineTextAlignment(.center)
    }
    
    private var testDeviceAudio: some View {
        VStack(spacing: 6) {
            Text("Test your Device’s audio".localized)
                .foregroundStyle(Color(hex: "#010A13"))
                .font(.figtree(.bold, size: 22))
            Text("Make sure your device produces \nclear and consistent sound".localized)
                .foregroundStyle(Color(hex: "#969DA3"))
                .font(.figtree(.semibold, size: 16))
                .padding(.top, 4)
            
            Image(viewModel.isLeftBeingChecked ? .leftEarTest : .rightEarTest)
                .resizable()
                .scaledToFit()
                .padding(.horizontal, 75)
                .padding(10)
                .padding(.top, 20)
            
            HStack {
                Text(viewModel.isLeftBeingChecked ? "Left ear".localized : "Right ear".localized)
                    .foregroundStyle(Color(hex: "#010A13"))
                    .font(.figtree(.semibold, size: 18))
                Spacer()
            }
            .padding(.horizontal)
            .padding(.top)
            SegmentedProgressView(totalSegments: 8, progress: CGFloat(viewModel.initialVolumeInDB) / 75)
            
            VStack {
                Text("\(viewModel.initialVolumeInDB) dB")
                    .font(.figtree(.bold, size: 22))
                    .foregroundStyle(Color(hex: "#010A13"))
                    .padding(.vertical, 25)
            }
            Button {
                viewModel.handleCanHear()
            } label: {
                ZStack {
                    LinearGradient.appBlueGradient
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .shadow(color: Color(hex: "#1977DD").opacity(0.25),
                                radius: 10, x: 5, y: 5)
                    Text("I can hear".localized)
                        .foregroundStyle(.white)
                        .font(.figtree(.semibold, size: 18))
                }
                .frame(height: 62)
                .padding(.horizontal)
            }
            .buttonStyle(HapticButtonStyle())

            Button {
                viewModel.handleCantHear()
            } label: {
                ZStack {
                    Color(hex: "#FBFDFF")
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .overlay {
                            RoundedRectangle(cornerRadius: 20)
                                .stroke(Color(hex: "#3795FB"), lineWidth: 2)
                        }
                    Text("I can’t hear".localized)
                        .foregroundStyle(Color(hex: "#3795FB"))
                        .font(.figtree(.semibold, size: 18))
                }
                .frame(height: 62)
                .padding(.horizontal)
                .padding(.top, 10)
                .padding(.bottom, 10)
            }
            .buttonStyle(HapticButtonStyle())
        }
        .multilineTextAlignment(.center)
    }
    
    private var saveDeviceView: some View {
        VStack {
            Text("Create a Title & Icon".localized)
                .foregroundStyle(Color(hex: "#010A13"))
                .font(.figtree(.bold, size: 22))
                .padding(.top, 8)
            
            LazyVGrid(columns: viewModel.columns, spacing: 8) {
                ForEach(0..<10, id: \.self) { index in
                    Button {
                        viewModel.selectedIconIndex = index
                    } label: {
                        ZStack {
                            RoundedRectangle(cornerRadius: 16)
                                .foregroundStyle(Color(hex: "#FBFDFF"))
                                .frame(height: (UIScreen.main.bounds.width - 72) / 5)
                                .overlay {
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke((viewModel.selectedIconIndex == index) ? Color(hex: "#3795FB") : Color(hex: "#DFE2E5"), lineWidth: (viewModel.selectedIconIndex == index) ? 4 : 1)
                                }
                            
                            Image("deviceIcon\(index)".localized)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 30, height: 30, alignment: .center)
                        }
                    }
                }
            }
            .padding(.horizontal)
        
            TextField(text: $viewModel.deviceName,
                      prompt: Text("Enter your Profile Name".localized).foregroundColor(Color(hex: "#969DA3")).font(.figtree(.medium, size: 18)),
                      label: {})
            .foregroundStyle(Color(hex: "#010A13"))
            .font(.figtree(.semibold, size: 18))
            .padding(.horizontal, 20)
            .padding(.vertical, 21)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .foregroundStyle(Color(hex: "#FBFDFF"))
                    .overlay(content: {
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color(hex: "#DFE2E5"), lineWidth: 1)
                    })
            )
            .padding(.all)
            
            Spacer()
            
            Button {
                if let info = HeadphoneDataManager.shared.getCurrentHeadphoneInfo(), let selectedIconIndex = viewModel.selectedIconIndex {
                    HeadphoneDataManager.shared.saveOrUpdateHeadphone(
                        uniqueID: info.uniqueID,
                        name: viewModel.deviceName,
                        iconName: "deviceIcon\(selectedIconIndex)"
                    )
                    dismiss()
                }
            } label: {
                ZStack {
                    if viewModel.isSaveEnabled() {
                        LinearGradient.appBlueGradient
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                            .shadow(color: Color(hex: "#1977DD").opacity(0.25),
                                    radius: 10, x: 5, y: 5)
                    } else {
                        RoundedRectangle(cornerRadius: 20)
                            .foregroundStyle(Color(hex: "#DDE0E3"))
                    }
                    Text("Save".localized)
                        .foregroundStyle(viewModel.isSaveEnabled() ? .white : Color(hex: "#858B90"))
                        .font(.figtree(.semibold, size: 18))
                }
                .frame(height: 62)
                .padding(.horizontal)
            }
            .disabled(!viewModel.isSaveEnabled())
            .buttonStyle(HapticButtonStyle())

        }
    }
}

#Preview {
    AddDeviceView()
}

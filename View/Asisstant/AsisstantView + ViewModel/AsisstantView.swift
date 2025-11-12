import SwiftUI

struct AsisstantView: View {
    @StateObject private var viewModel = AsisstantViewModel()
    @StateObject private var subscriptionManager = SubscriptionManager.shared
    @Environment(\.scenePhase) private var scenePhase

    @State private var isShowingSubscription = false
    
    @Binding var isActiveTab: Bool
    @State private var previousActiveState: Bool = false

    var body: some View {
        ZStack {
            back
            VStack(spacing: 22) {
                topBarItems
                topButtons
                if viewModel.isConnected {
                    currentDeviceView
                } else {
                    emptyView
                }
            }
            .padding(.horizontal)
            
            if viewModel.isLoading && (viewModel.isHeadphoneMic || viewModel.isPhoneMic) {
                VStack {
                    HStack {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: Color(hex: "#3795FB")))
                            .scaleEffect(1.2)
                            .padding()
                            .background(.ultraThinMaterial)
                            .clipShape(Circle())
                            .shadow(radius: 6)
                            .padding(.top, 20)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                .transition(.opacity)
                .animation(.easeInOut(duration: 0.25), value: viewModel.isLoading)
            }
        }
        .onAppear {
            print("🟢 AsisstantView onAppear - isActiveTab: \(isActiveTab)")
            viewModel.loadConnectedHeadphones()
            previousActiveState = isActiveTab
            
            if !isActiveTab {
                // If appearing but not active tab, stop audio
                viewModel.stopAudioProcessing()
            }
        }
        .onDisappear {
            print("🔴 AsisstantView onDisappear")
            // When view disappears, stop everything
            viewModel.stopAudioProcessing()
        }
        .alert("Error".localized,
               isPresented: $viewModel.showErrorAlert) {
            Button("OK") {}
                .buttonStyle(HapticButtonStyle())
        } message: {
            if let message = viewModel.errorMessage {
                Text(message)
            } else {
                Text("We couldn't detect your headphones.\nPlease make sure they're connected and try again.".localized)
            }
        }
        .onChange(of: viewModel.currentVolume) { newVolume in
            viewModel.setSystemVolume(newVolume)
        }
        .onChange(of: isActiveTab) { newValue in
            if newValue {
//                viewModel.resumeAudioSessionIfNeeded()
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                      viewModel.stopAudioProcessing()
                  }
            }
        }
        .onChange(of: scenePhase) { newPhase in
            handleScenePhaseChange(newPhase)
        }
    }
    
    private var back: some View {
        Color(hex: "#FBFDFF")
            .ignoresSafeArea()
    }
    
    private var topBarItems: some View {
        HStack {
            Text("Assistant".localized)
                .font(.figtree(.bold, size: 28))
                .foregroundStyle(Color(hex: "#010A13"))
            Spacer()
            if viewModel.isConnected {
                Button {
                    if subscriptionManager.isSubscribed {
                        NavigationManager.shared.push(AddDeviceView(isAddItem: true))
                    } else {
                        NavigationManager.shared.push(OnboardingView(currentIndex: 4, isDismissAllowed: true))
                    }
                } label: {
                    ZStack {
                        LinearGradient.appBlueGradient
                            .clipShape(Circle())
                            .shadow(color: Color(hex: "#1977DD").opacity(0.25), radius: 10, x: 5, y: 5)
                        
                        Image(systemName: "plus")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 16, height: 16, alignment: .center)
                            .fontWeight(.bold)
                            .foregroundStyle(.white)
                    }
                    .frame(width: 40, height: 40, alignment: .center)
                }
                .buttonStyle(HapticButtonStyle())
            }
        }
    }
    
    private var topButtons: some View {
        HStack(spacing: 9) {
            cell(icon: .superBoostIcon, title: "super_boost".localized, isOn: $viewModel.isSuperBoost)
            cell(icon: .noiseReductionIcon, title: "noise_reduction".localized, isOn: $viewModel.isNoiseReduction)
        }
    }
    
    @ViewBuilder
    func cell(icon: ImageResource, title: String, isOn: Binding<Bool>) -> some View {
        Button {
            if subscriptionManager.isSubscribed {
                if viewModel.isConnected {
                    if icon == .superBoostIcon {
                        viewModel.toggleSuperBoost()
                    } else {
                        viewModel.toggleNoiseReduction()
                    }
                } else {
                    viewModel.showErrorAlert = true
                }
            } else {
                NavigationManager.shared.push(OnboardingView(currentIndex: 4, isDismissAllowed: true))
            }
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 24)
                    .foregroundStyle(Color(hex: "#FBFDFF"))
                    .overlay {
                        RoundedRectangle(cornerRadius: 24)
                            .stroke(isOn.wrappedValue ? Color(hex: "#3795FB") : Color(hex: "#E1E8ED"), lineWidth: isOn.wrappedValue ? 3 : 2)
                    }
                    .shadow(color: isOn.wrappedValue ? Color(hex: "#1977DD").opacity(0.25) : .clear, radius: 10, x: 5, y: 5)

                HStack {
                    ZStack {
                        Circle()
                            .foregroundStyle(LinearGradient(colors: [Color(hex: "#33BEFA"), Color(hex: "#3795FB")], startPoint: .top, endPoint: .bottom))
                            .shadow(color: Color(hex: "#1977DD").opacity(0.25), radius: 10, x: 5, y: 5)
                        Image(icon)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 20, height: 20, alignment: .center)
                    }
                    .frame(width: 40, height: 40, alignment: .center)
                    
                    Text(title)
                        .font(.figtree(.semibold, size: 16))
                        .foregroundStyle(Color(hex: "#010A13"))
                        .multilineTextAlignment(.leading)
                    Spacer()
                }
                .padding(.horizontal, 18)
            }
            .frame(height: 72)
        }
        .buttonStyle(HapticButtonStyle())
    }
    
    private var emptyView: some View {
        VStack(spacing: 0) {
            Spacer()
            Image(.asisstantEmptyViewIcon)
                .resizable()
                .scaledToFit()
                .frame(width: 110, height: 110, alignment: .center)
            Text("No device connected yet".localized)
                .foregroundStyle(Color(hex: "#010A13"))
                .font(.figtree(.bold, size: 22))
                .padding(.horizontal)
            Text("Connect your hearing device to \nstart improving your hearing experience".localized)
                .foregroundStyle(Color(hex: "#969DA3"))
                .font(.figtree(.semibold, size: 16))
                .padding(.top, 5)
                .padding(.horizontal)
            
            Button {
                if subscriptionManager.isSubscribed {
                    NavigationManager.shared.push(AddDeviceView())
                } else {
                    NavigationManager.shared.push(OnboardingView(currentIndex: 4, isDismissAllowed: true))
                }
            } label: {
                ZStack {
                    LinearGradient.appBlueGradient
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .shadow(color: Color(hex: "#1977DD").opacity(0.25), radius: 10, x: 5, y: 5)
                    Text("Connect Device".localized)
                        .foregroundStyle(.white)
                        .font(.figtree(.extrabold, size: 18))
                }
                .frame(height: 62)
                .padding(.horizontal, 31)
                .padding(.top, 29)
                .padding(.horizontal, 46)
            }
            .buttonStyle(HapticButtonStyle())

            Spacer()
        }
        .multilineTextAlignment(.center)
        .padding(.bottom, 60)
    }
    
    private var currentDeviceView: some View {
        VStack(spacing: 22) {
            Button {
                NavigationManager.shared.push(DeviceHistoryView())
            } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 15)
                        .foregroundStyle(Color(hex: "#3795FB").opacity(0.15))
                    HStack(spacing: 8) {
                        Text(viewModel.connectedDevice?.deviceName ?? "Unknown Device".localized)
                            .foregroundStyle(Color(hex: "#3795FB"))
                            .font(.figtree(.bold, size: 18))
                        
                        Image(systemName: "chevron.down")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 12, height: 7, alignment: .center)
                            .foregroundStyle(Color(hex: "#3795FB"))
                            .fontWeight(.semibold)
                    }
                }
                .frame(height: 56)
            }
            .buttonStyle(HapticButtonStyle())

            VolumeChangerView(
                volume: $viewModel.currentVolume,
                width: UIScreen.main.bounds.height / 12.15,
                height: UIScreen.main.bounds.height / 27
            )
            .padding(.bottom, -20)
            
            Spacer()
            
            if viewModel.isSuperBoost || viewModel.isNoiseReduction {
                bottomButtonsView
                    .padding(.bottom, 120)
                    .padding(.top, -20)
            }
        }
    }
    
    private var bottomButtonsView: some View {
        HStack(spacing: 15) {
            Button {
                viewModel.selectMicrophone(usePhoneMic: false)
            } label: {
                HStack(spacing: 9) {
                    Spacer()
                    Image(.asisstantBottomHeadphoneButton)
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 20, height: 20, alignment: .center)
                    
                    Text("Headphones".localized)
                        .font(.figtree(.semibold, size: 16))
                    Spacer()
                }
                .lineLimit(1)
                .foregroundStyle(viewModel.isHeadphoneMic ? Color(hex: "#3795FB") : Color(hex: "#969DA3"))
                .frame(maxWidth: .infinity)
                .opacity(viewModel.isHeadphoneMic ? 1.0 : 0.6)
            }
            .buttonStyle(HapticButtonStyle())
            .disabled(!viewModel.isConnected)

            RoundedRectangle(cornerRadius: 0)
                .foregroundStyle(Color(hex: "#E1E8ED"))
                .frame(width: 2, height: 24)
            
            Button {
                viewModel.selectMicrophone(usePhoneMic: true)
            } label: {
                HStack(spacing: 9) {
                    Spacer()
                    Image(.asisstantBottomPhoneMicButton)
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 20, height: 20, alignment: .center)
                    
                    Text("Phone Mic".localized)
                        .font(.figtree(.semibold, size: 16))
                    Spacer()
                }
                .lineLimit(1)
                .foregroundStyle(viewModel.isPhoneMic ? Color(hex: "#3795FB") : Color(hex: "#969DA3"))
                .frame(maxWidth: .infinity)
                .opacity(viewModel.isPhoneMic ? 1.0 : 0.6)
            }
            .buttonStyle(HapticButtonStyle())
            .disabled(!viewModel.isConnected)
        }
        .frame(height: 44)
        .background(
            RoundedRectangle(cornerRadius: 15)
                .overlay(content: {
                    RoundedRectangle(cornerRadius: 15)
                        .stroke(Color(hex: "#E1E8ED"), lineWidth: 2)
                })
        )
    }
    
    private func handleScenePhaseChange(_ phase: ScenePhase) {
         switch phase {
         case .background:
             // Only keep audio running if we're on the Assistant tab
             if isActiveTab {
                 print("📱 App going to background - Assistant tab is active, continuing audio")
                 viewModel.allowBackgroundAudio()
             } else {
                 print("📱 App going to background - Assistant tab not active, stopping audio")
                 viewModel.stopAudioProcessing()
             }
             
         case .inactive:
             // App is transitioning (e.g., control center, notification)
             print("⏸️ App became inactive")
             
         case .active:
             // App came back to foreground
             if isActiveTab {
                 print("▶️ App became active - on Assistant tab")
             } else {
                 print("▶️ App became active - not on Assistant tab")
             }
             
         @unknown default:
             break
         }
     }
}

#Preview {
    NavigationView {
        AsisstantView(isActiveTab: .constant(true))
    }
}

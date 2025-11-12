
import SwiftUI

struct SettingsView: View {
    @StateObject private var subscriptionManager = SubscriptionManager.shared
    @AppStorage("CurrentAppIcon") private var currentSelection: CustomAppIcon = .defaultIcon
    @State private var showIconsSwitch: Bool = false
    @State private var showSubscription: Bool = false
    var body: some View {
        ZStack {
            back
            VStack(spacing: 15) {
                topView
                
                ScrollView {
                    VStack(spacing: 10) {
                        if subscriptionManager.isSubscribed {
                            
                        } else {
                            upgradeProButton
                        }
                        Button {
                            showIconsSwitch = true
                        } label: {
                            cell(icon: .replaceIcon, title: "replace_icon".localized)
                        }
                        .buttonStyle(HapticButtonStyle())

                        Button {
                            showSubscription = true
                        } label: {
                            cell(icon: .subscriptionPlans, title: "subscription_plans".localized)
                        }
                        .buttonStyle(HapticButtonStyle())

                        Button {
                            shareApp()
                        } label: {
                            cell(icon: .shareSettings, title: "share_with_others".localized)
                        }
                        .buttonStyle(HapticButtonStyle())

                        Button {
                            openURL(Config.privacy.rawValue)
                        } label: {
                            cell(icon: .privacyPolicyIcon, title: "privacy_policy".localized)
                        }
                        .buttonStyle(HapticButtonStyle())

                        Button {
                            openURL(Config.terms.rawValue)
                        } label: {
                            cell(icon: .termsOfUse, title: "terms_of_use".localized)
                        }
                        .buttonStyle(HapticButtonStyle())

                    }
                    .padding(.horizontal)
                    .padding(.bottom, 60)
                }
            }
            if showIconsSwitch {
                switchIconsView
            }
        }
        .sheet(isPresented: $showSubscription) {
            SubscriptionPlansView()
        }
    }
    
    private func openURL(_ urlString: String) {
        if let url = URL(string: urlString) {
            UIApplication.shared.open(url)
        }
    }

    private func shareApp() {
        guard let url = URL(string: "https://apps.apple.com/app/id\(Config.appID.rawValue)") else { return }
        let activityVC = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        
        if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let rootVC = scene.windows.first?.rootViewController {
            rootVC.present(activityVC, animated: true)
        }
    }

    
    private var back: some View {
        Color(hex: "#FBFDFF")
            .ignoresSafeArea()
    }
    
    private var topView: some View {
        HStack {
            Text("Settings".localized)
                .font(.figtree(.bold, size: 28))
                .foregroundStyle(Color(hex: "#010A13"))
            Spacer()
        }
        .padding(.horizontal)
    }
    
    private var upgradeProButton: some View {
        Button {
            NavigationManager.shared.push(OnboardingView(currentIndex: 4, isDismissAllowed: true))
        } label: {
            RoundedRectangle(cornerRadius: 20)
                .foregroundStyle(LinearGradient.appBlueGradient)
                .frame(height: 160)
                .shadow(color: .white.opacity(0.25), radius: 10, x: -5, y: -5)
                .overlay(alignment: .trailing) {
                    Image(.upgradeProButton)
                        .resizable()
                        .scaledToFit()
                }
                .overlay(alignment: .leading) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Complete Freedom".localized)
                            .foregroundStyle(.white)
                            .font(.figtree(.bold, size: 22))
                        HStack {
                            Text("Enjoy all tools, zero limits".localized)
                                .foregroundStyle(.white)
                                .font(.figtree(.medium, size: 16))
                            Spacer()
                        }
                        .frame(width: 211, height: 40)
                        Spacer()
                        Text("Upgrade to PRO".localized)
                            .foregroundStyle(Color(hex: "#010A13"))
                            .font(.figtree(.extrabold, size: 18))
                            .padding(14)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .foregroundStyle(.white)
                                    .shadow(color: .white.opacity(0.17), radius: 17, x: 5, y: 5)
                            )
                    }
                    .padding()
                }
        }
        .buttonStyle(HapticButtonStyle())

    }
    
    @ViewBuilder
    func cell(icon: ImageResource, title: String) -> some View {
        HStack(spacing: 20) {
            Image(icon)
                .resizable()
                .scaledToFit()
                .frame(width: 30, height: 30, alignment: .center)
            
            Text(title)
                .font(.figtree(.bold, size: 18))
                .foregroundStyle(Color(hex: "#010A13"))
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .resizable()
                .scaledToFit()
                .frame(width: 13, height: 13, alignment: .center)
        }
        .padding()
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color(hex: "#DFE2E5"), lineWidth: 1)
        }
    }
    
    private var switchIconsView: some View {
        ZStack {
            Color(hex: "#181818").opacity(0.35)
                .blur(radius: 10)
                .ignoresSafeArea()
                .onTapGesture {
                    showIconsSwitch = false
                }
            
            VStack(spacing: 20) {
                HStack {
                    Spacer()
                    Button {
                        showIconsSwitch = false
                    } label: {
                        Image(systemName: "xmark")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 15, height: 15, alignment: .center)
                            .bold()
                            .foregroundStyle(Color(hex: "#969DA3"))
                    }
                    .buttonStyle(HapticButtonStyle())

                }
                
                Text("Switch icon".localized)
                    .foregroundStyle(Color(hex: "#010A13"))
                    .font(.figtree(.extrabold, size: 22))
                
                HStack {
                    ForEach(CustomAppIcon.allCases) { icon in
                        Button {
                            withAnimation {
                                currentSelection = icon
                                AppIconManager.shared.setAppIcon(to: icon)
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            }
                        } label: {
                            Image(icon == .defaultIcon ? .appIcon0 : .appIcon1)
                                .resizable()
                                .scaledToFit()
                                .frame(width: (UIScreen.main.bounds.width - 120) / 2, height: (UIScreen.main.bounds.width - 120) / 2)
                                .clipShape(RoundedRectangle(cornerRadius: 20))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 20)
                                        .stroke(currentSelection == icon ? Color(hex: "#010A13") : Color(hex: "#DFE2E5"), lineWidth: currentSelection == icon ? 3 : 2)
                                }
                        }
                        .buttonStyle(HapticButtonStyle())
                    }
                }
            }
            .padding()
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 24)
                    .foregroundStyle(Color(hex: "#FBFDFF"))
            )
            .padding(.horizontal, 30)
        }
    }
}

#Preview {
    SettingsView()
}

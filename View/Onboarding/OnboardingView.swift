import SwiftUI
internal import StoreKit
import ApphudSDK

struct OnboardingView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @StateObject private var subscriptionManager = SubscriptionManager.shared
    @State var currentIndex: Int = 0
    @State private var isYearly: Bool = true
    @State private var isShowingSubscription = false
    @State private var weeklyPrice: String = ""
    @State private var yearlyPrice: String = ""
    @State private var isPriceLoading = false
    @Environment(\.dismiss) private var dismiss
    @State var isDismissAllowed: Bool = false

    @State private var showAlert = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""

    let texts: [Text] = [
        Text(localized: "Smarter Way to ".localized, textCase: .capitalized)
            .foregroundColor(Color(hex: "#010A13"))
        +
        Text("\n")
        +
        Text(localized: "Hear Clearly".localized, textCase: .capitalized)
            .foregroundColor(Color(hex: "#3795FB")),
        
        Text(localized: "Crystal-Clear ".localized , textCase: .capitalized)
            .foregroundColor(Color(hex: "#3795FB"))
        +
        Text("\n")
        +
        Text(localized: "Recordings, Instantly".localized, textCase: .capitalized)
            .foregroundColor(Color(hex: "#010A13")),
        
        Text(localized: "Loved ".localized, textCase: .capitalized)
            .foregroundColor(Color(hex: "#010A13"))
        +
        Text(" ")
        +
        Text(localized: "by thousands ".localized, textCase: .capitalized)
            .foregroundColor(Color(hex: "#3795FB"))
        +
        Text("\n")
        +
        Text(localized: "of users".localized, textCase: .capitalized)
            .foregroundColor(Color(hex: "#010A13")),
        
        Text(localized: "Customize ".localized, textCase: .capitalized)
            .foregroundColor(Color(hex: "#010A13"))
        +
        Text("\n")
        +
        Text(localized: "your assistant".localized, textCase: .capitalized)
            .foregroundColor(Color(hex: "#3795FB")),
        
        Text(localized: "Never Miss ".localized, textCase: .capitalized)
            .foregroundColor(Color(hex: "#3795FB"))
        +
        Text("\n")
        +
        Text(localized: "a Sound Again".localized, textCase: .capitalized)
            .foregroundColor(Color(hex: "#010A13"))
    ]
    
    let subtitles: [String] = [
        "hear_sound_clearly",
        "enhance_every_word",
        "real_feedback_people",
        "customize_your_assistant",
        "unlock_all_features"
    ]
    
    var body: some View {
        ZStack {
            Color(hex: "#FBFDFF")
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                VStack {
                    titleView
                        .frame(maxHeight: 100)
                    Spacer(minLength: 10)
                    centerImage
                        .frame(maxHeight: .infinity)
                }
                .padding(.top, UIScreen.main.bounds.height / 20)
                
                Spacer(minLength: 10)
                
                bottomButtons
                    .padding(.horizontal)
                    .padding(.bottom)
            }
        }
        .navigationBarBackButtonHidden()
        .sheet(isPresented: $isShowingSubscription) {
            SubscriptionPlansView()
        }
        .onAppear {
            loadPrices()
        }
        .onChange(of: isYearly) { _ in
            loadPrices()
        }
        .alert(alertTitle, isPresented: $showAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(alertMessage)
        }
        .onChange(of: subscriptionManager.isSubscribed) { isSubscribed in
            if isSubscribed {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    NavigationManager.shared.push(TabView())
                }
            }
        }
    }
    
    private var titleView: some View {
        VStack(spacing: 0) {
            texts[currentIndex]
                .frame(height: 65)
                .font(.figtree(.extrabold, size: 22))

            if currentIndex == 4 {
                if isPriceLoading {
                    Text("Unlocking...")
                        .foregroundStyle(Color(hex: "#969DA3"))
                        .frame(height: 35)
                        .font(.figtree(.medium, size: 13))
                        .redacted(reason: .placeholder)
                } else {
                    let pricePart = "\(isYearly ? yearlyPrice : weeklyPrice)/\(isYearly ? "year".localized : "week".localized)"
                    let fullText = String(
                        format: NSLocalizedString("unlock_all_features".localized, comment: ""),
                        pricePart
                    )

                    let parts = fullText.components(separatedBy: pricePart)

                    (
                        Text(parts.first ?? "")
                            .foregroundColor(Color(hex: "#969DA3")) +
                        Text(pricePart)
                            .foregroundColor(.black) +
                        Text(parts.count > 1 ? parts[1] : "")
                            .foregroundColor(Color(hex: "#969DA3"))
                    )
                    .frame(height: 35)
                    .font(.figtree(.medium, size: 13))
                }
            } else {
                Text(subtitles[currentIndex].localized)
                    .frame(height: 35)
                    .foregroundStyle(Color(hex: "#969DA3"))
                    .font(.figtree(.medium, size: 13))
            }
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal)
    }
    
    private var centerImage: some View {
        VStack(spacing: 0) {
            Image(UIScreen.main.bounds.height <= 667 ? "onbSE\(currentIndex)" : "onb\(currentIndex)")
                .resizable()
                .scaledToFit()
                .overlay(alignment: .bottom) {
                    if currentIndex == 4 {
                        HStack {
                            Button {
                                isYearly = true
                            } label: {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 16)
                                        .foregroundStyle(isYearly ? LinearGradient(colors: [Color(hex: "#33BEFA"), Color(hex: "#3795FB")], startPoint: .top, endPoint: .bottom) : LinearGradient(colors: [.clear], startPoint: .top, endPoint: .bottom))
                                    
                                    Text("Year".localized)
                                        .foregroundStyle(isYearly ? .white : Color(hex: "#969DA3"))
                                        .font(.figtree(.medium, size: 16))
                                }
                            }
                            .buttonStyle(HapticButtonStyle())

                            Button {
                                isYearly = false
                            } label: {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 16)
                                        .foregroundStyle(!isYearly ? LinearGradient(colors: [Color(hex: "#33BEFA"), Color(hex: "#3795FB")], startPoint: .top, endPoint: .bottom) : LinearGradient(colors: [.clear], startPoint: .top, endPoint: .bottom))
                                    
                                    Text("Week".localized)
                                        .foregroundStyle(!isYearly ? .white : Color(hex: "#969DA3"))
                                        .font(.figtree(.medium, size: 16))
                                }
                            }
                            .buttonStyle(HapticButtonStyle())
                        }
                        .background(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .frame(height: 45)
                        .padding(.horizontal, 34)
                        .padding(.bottom, 26)
                        .shadow(color: .black.opacity(0.15), radius: 10, x: 1, y: 5)
                    }
                }
            
            Button {
                if currentIndex < 4 {
                    currentIndex += 1
                    if currentIndex == 2 {
                        if let scene = UIApplication.shared.connectedScenes
                            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene {
                            SKStoreReviewController.requestReview(in: scene)
                        }
                    }
                } else {
                    Task {
                        guard let paywall = subscriptionManager.paywall else {
                            await subscriptionManager.fetchPaywall()
                            return
                        }

                        if let product = paywall.products.first(where: {
                            subscriptionManager.getProductType($0) == (isYearly ? "yearly" : "weekly")
                        }) {
                            let success = await subscriptionManager.purchase(product: product)
                            if success {
                                NavigationManager.shared.push(TabView())
                            }
                        }
                    }
                }
            } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 20)
                        .foregroundStyle(LinearGradient(colors: [Color(hex: "#33BEFA"), Color(hex: "#3795FB")], startPoint: .top, endPoint: .bottom))
                        .shadow(color: Color(hex: "#1977DD").opacity(0.25), radius: 10, x: 5, y: 5)
                    
                    Text("Continue".localized)
                        .font(.figtree(.bold, size: 18))
                        .foregroundStyle(.white)
                }
                .frame(height: 63)
                .padding(.bottom)
                .padding(.horizontal, 35)
            }
            .buttonStyle(HapticButtonStyle())
        }
    }
    
    private var bottomButtons: some View {
        HStack(spacing: currentIndex == 4 ? 35 : 55) {
            Button {
                openURL(Config.privacy.rawValue)
            } label: {
                Text("Privacy".localized)
            }
            .buttonStyle(HapticButtonStyle())

            Button {
                Task {
                    await restorePurchases()
                }
            } label: {
                Text("Restore".localized)
            }
            .buttonStyle(HapticButtonStyle())

            Button {
                openURL(Config.terms.rawValue)
            } label: {
                Text("Terms".localized)
            }
            .buttonStyle(HapticButtonStyle())

            if currentIndex == 4 {
                Button {
                    if isDismissAllowed {
                        dismiss()
                    } else {
                        NavigationManager.shared.push(TabView())
                    }
                } label: {
                    Text("Not Now".localized)
                }
                .buttonStyle(HapticButtonStyle())
            }
        }
        .lineLimit(1)
        .foregroundStyle(Color(hex: "#909293"))
        .font(.figtree(.medium, size: 12))
    }
    
    private func loadPrices() {
        isPriceLoading = true
        Task {
            await subscriptionManager.fetchPaywall()
            if let paywall = subscriptionManager.paywall {
                for product in paywall.products {
                    let price = subscriptionManager.formatPrice(product)
                    if subscriptionManager.getProductType(product) == "yearly" {
                        yearlyPrice = price
                    } else {
                        weeklyPrice = price
                    }
                }
            }
            isPriceLoading = false
        }
    }
    
    func restorePurchases() async {
        let success = await subscriptionManager.restorePurchases()
        await MainActor.run {
            if success {
                alertTitle = "Restore Successful".localized
                alertMessage = "Your previous purchases have been successfully restored.".localized
                showAlert = true
            } else {
                alertTitle = "Restore Failed".localized
                alertMessage = "No active subscription found or restore failed. Please try again later.".localized
                showAlert = true
            }
        }
    }

    private func openURL(_ urlString: String) {
        if let url = URL(string: urlString) {
            UIApplication.shared.open(url)
        }
    }
}

#Preview {
    OnboardingView()
}

import SwiftUI
import ApphudSDK
import Combine
internal import StoreKit

struct SubscriptionPlansView: View {
    @StateObject private var viewModel = SubscriptionPlansViewModel()
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ZStack {
            back
            VStack {
                topView
                if viewModel.isLoading {
                    loadingView
                } else if let allPaywall = viewModel.allPaywall, !allPaywall.products.isEmpty {
                    centerContentAllPlacement(paywall: allPaywall)
                    tryForFreeButton
                    bottomButtons
                } else if let paywall = viewModel.paywall, !paywall.products.isEmpty {
                    centerContent(paywall: paywall)
                    tryForFreeButton
                    bottomButtons
                } else {
                    errorView
                }
            }
            .padding(.horizontal)
        }
        .onAppear {
            Task {
                await viewModel.fetchPaywall()
                await viewModel.fetchAllPaywall()
            }
        }
        .sheet(isPresented: $viewModel.isShowingRateApp) {
            RateAppView()
        }
    }
    
    private var back: some View {
        Color(hex: "#FBFDFF")
            .ignoresSafeArea()
    }
    
    private var topView: some View {
        VStack(spacing: 25) {
            Capsule()
                .foregroundStyle(.gray.opacity(0.6))
                .frame(width: 40, height: 6, alignment: .center)
                .padding(.top, 8)
            HStack {
                Text("Subscription plans".localized)
                    .foregroundStyle(Color(hex: "#010A13"))
                    .font(.figtree(.bold, size: 28))
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 16, height: 16, alignment: .center)
                        .bold()
                        .foregroundStyle(Color(hex: "#181818"))
                }
                .buttonStyle(HapticButtonStyle())
            }
        }
    }
    
    private var loadingView: some View {
        VStack(spacing: 20) {
            ProgressView()
                .scaleEffect(1.5)
                .tint(Color(hex: "#3795FB"))
            
            Text("Loading subscription plans...".localized)
                .font(.figtree(.medium, size: 16))
                .foregroundColor(Color(hex: "#969DA3"))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var errorView: some View {
        VStack(spacing: 20) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 50))
                .foregroundColor(Color(hex: "#FF6B6B"))
            
            Text("Failed to load subscription plans".localized)
                .font(.figtree(.semibold, size: 18))
                .foregroundColor(Color(hex: "#010A13"))
            
            if let error = viewModel.error {
                Text(error)
                    .font(.figtree(.medium, size: 14))
                    .foregroundColor(Color(hex: "#969DA3"))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            
            Text("Please check:".localized)
                .font(.figtree(.semibold, size: 14))
                .foregroundColor(Color(hex: "#010A13"))
                .padding(.top)
            
            VStack(alignment: .leading, spacing: 8) {
                Text("• Product IDs match in App Store Connect".localized)
                Text("• Products are approved and available".localized)
                Text("• Apphud dashboard has correct product IDs".localized)
                Text("• Using correct placement identifier".localized)
            }
            .font(.figtree(.regular, size: 12))
            .foregroundColor(Color(hex: "#969DA3"))
            
            Button("Retry".localized) {
                Task {
                    await viewModel.fetchPaywall()
                    await viewModel.fetchAllPaywall()
                }
            }
            .foregroundColor(Color(hex: "#3795FB"))
            .font(.figtree(.semibold, size: 16))
            .padding(.top)
        }
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private func centerContent(paywall: ApphudPaywall) -> some View {
        let targetProducts = ["year.20.nt", "week.5.nt"]
        let validProducts = paywall.products.filter { product in
            targetProducts.contains(product.productId) && product.skProduct != nil
        }
        
        return ScrollView {
            VStack(spacing: 20) {
                featuresCell(icon: .superBoostIcon, title: "super_boostt".localized)
                featuresCell(icon: .noiseReductionIcon, title: "noise_reductionn".localized)
                featuresCell(icon: .dictofon, title: "add_records_and_profiles".localized)
                
                if validProducts.isEmpty {
                    Text("No valid subscription products available".localized)
                        .font(.figtree(.medium, size: 14))
                        .foregroundColor(Color(hex: "#969DA3"))
                        .padding()
                } else {
                    VStack(spacing: 10) {
                        ForEach(Array(validProducts.enumerated()), id: \.element.productId) { index, product in
                            Button {
                                viewModel.subscriptionIndex = index
                                viewModel.selectedProduct = product
                            } label: {
                                let productType = viewModel.getProductType(product)
                                let title = productType == "yearly" ? "yearly".localized : "3_day_free_trial".localized
                                let price = viewModel.formatPrice(product)
                                plansCell(title: title, price: "\(price)/\(productType == "yearly" ? "year".localized : "week".localized)", isSelected: (viewModel.selectedProduct?.productId == product.productId))
                            }
                            .buttonStyle(HapticButtonStyle())
                        }
                    }
                }
            }
        }
    }
    
    private func centerContentAllPlacement(paywall: ApphudPaywall) -> some View {
        let validProducts = paywall.products.filter { product in
            product.skProduct != nil
        }
        
        return ScrollView {
            VStack(spacing: 20) {
                featuresCell(icon: .superBoostIcon, title: "super_boostt".localized)
                featuresCell(icon: .noiseReductionIcon, title: "noise_reductionn".localized)
                featuresCell(icon: .dictofon, title: "add_records_and_profiles".localized)
                
                if validProducts.isEmpty {
                    Text("No valid subscription products available".localized)
                        .font(.figtree(.medium, size: 14))
                        .foregroundColor(Color(hex: "#969DA3"))
                        .padding()
                } else {
                    VStack(spacing: 10) {
                        ForEach(Array(validProducts.enumerated()), id: \.element.productId) { index, product in
                            Button {
                                viewModel.subscriptionIndex = index
                                viewModel.selectedProduct = product
                            } label: {
                                let title = getTitleForProduct(product)
                                let priceWithPeriod = formattedPriceWithPeriod(for: product)
                                plansCell(title: title, price: priceWithPeriod, isSelected: (viewModel.selectedProduct?.productId == product.productId))
                            }
                            .buttonStyle(HapticButtonStyle())
                        }
                    }
                }
            }
        }
    }
    
    func getTitleForProduct(_ product: ApphudProduct) -> String {
        guard let period = product.skProduct?.subscriptionPeriod else {
            return "one_time"
        }

        switch period.unit {
        case .day:
            if period.numberOfUnits == 7 {
                return "weekly".localized
            } else {
                return "daily".localized
            }
        case .week:
            return "weekly".localized
        case .month:
            return period.numberOfUnits == 12 ? "yearly".localized : "monthly".localized
        case .year:
            return "yearly".localized
        @unknown default:
            return "unknown"
        }
    }

    
    private func formattedPriceWithPeriod(for product: ApphudProduct) -> String {
        let price = viewModel.formatPrice(product)
        
        if let period = product.skProduct?.subscriptionPeriod {
            let unit: String
            switch period.unit {
            case .day:
                if period.numberOfUnits == 7 {
                    unit = "week".localized
                } else {
                    unit = "day".localized
                }
            case .week:
                unit = "week".localized
            case .month:
                unit = period.numberOfUnits == 12 ? "year".localized : "month".localized
            case .year:
                unit = "year".localized
            @unknown default:
                unit = ""
            }
            return "\(price)/\(unit)"
        } else {
            return price
        }
    }
    
    @ViewBuilder
    func featuresCell(icon: ImageResource, title: String) -> some View {
        HStack(spacing: 6) {
            Image(icon)
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: 22, height: 22, alignment: .center)
                .foregroundStyle(Color(hex: "#3795FB"))
            
            Text(title)
                .foregroundStyle(Color(hex: "#181818"))
                .font(.figtree(.medium, size: 16))
            
            Spacer()
        }
        .padding(.bottom)
        .overlay(alignment: .bottom) {
            Divider()
                .foregroundStyle(Color(hex: "#DFE2E5"))
                .frame(height: 1)
        }
    }
    
    @ViewBuilder
    func plansCell(title: String, price: String, isSelected: Bool) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.figtree(.bold, size: 18))
                    .foregroundStyle(Color(hex: "#010A13"))
                
                Text(price)
                    .font(.figtree(.medium, size: 14))
                    .foregroundStyle(Color(hex: "#969DA3"))
            }
            
            Spacer()
            
            ZStack {
                Circle()
                    .frame(width: 30, height: 30, alignment: .center)
                    .foregroundStyle(isSelected ? LinearGradient.appBlueGradient : LinearGradient(colors: [.clear], startPoint: .top, endPoint: .bottom))
                    .overlay {
                        Circle()
                            .stroke(isSelected ? .clear : Color(hex: "#DFE2E5"), lineWidth: 2)
                    }
                
                if isSelected {
                    Image(systemName: "checkmark")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 12, height: 9, alignment: .center)
                        .foregroundStyle(.white)
                }
            }
        }
        .padding()
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .stroke(isSelected ? Color(hex: "#3795FB") : Color(hex: "#DFE2E5"), lineWidth: isSelected ? 4 : 2)
                .padding(2)
        }
    }
    
    private var bottomButtons: some View {
        HStack(spacing: 55) {
            Button {
                openURL(Config.privacy.rawValue)
            } label: {
                Text("Privacy".localized)
            }
            .buttonStyle(HapticButtonStyle())

            Button {
                Task {
                    await viewModel.restorePurchases()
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
        }
        .foregroundStyle(Color(hex: "#909293"))
        .font(.figtree(.medium, size: 12))
    }
    
    private func openURL(_ urlString: String) {
        if let url = URL(string: urlString) {
            UIApplication.shared.open(url)
        }
    }
    
    private var tryForFreeButton: some View {
        Button {
            Task {
                await viewModel.purchaseSelectedPlan()
            }
        } label: {
            ZStack {
                LinearGradient.appBlueGradient
                    .cornerRadius(20)
                    .frame(height: 62)
                Text("Try For Free".localized)
                    .font(.figtree(.semibold, size: 18))
                    .foregroundStyle(.white)
            }
            .padding(.bottom, 20)
        }
        .buttonStyle(HapticButtonStyle())
        .disabled(viewModel.isLoading || viewModel.selectedProduct == nil)
        .opacity((viewModel.isLoading || viewModel.selectedProduct == nil) ? 0.6 : 1.0)
    }
}

#Preview {
    SubscriptionPlansView()
}

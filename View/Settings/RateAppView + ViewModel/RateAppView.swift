
import SwiftUI
internal import StoreKit

struct RateAppView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ZStack {
            back
            content
        }
    }
    
    private var back: some View {
        Color(hex: "#181818").opacity(0.35)
            .blur(radius: 10)
            .ignoresSafeArea()
            .onTapGesture {
                dismiss()
            }
    }
    
    private var content: some View {
        VStack(spacing: 10) {
            Image(.rateAppTop)
                .resizable()
                .scaledToFit()
            
            Text("Enjoying this App?".localized)
                .foregroundStyle(Color(hex: "#010A13"))
                .font(.figtree(.bold, size: 22))
            
            Text("We'd love to know if you're \nhaving great experience".localized)
                .multilineTextAlignment(.center)
                .font(.figtree(.medium, size: 16))
                .foregroundStyle(Color(hex: "#969DA3"))
            
            Button {
                openAppStoreForRating()
            } label: {
                ZStack {
                    LinearGradient.appBlueGradient
                        .cornerRadius(20)
                        .frame(height: 62)
                    Text("Send Feedback".localized)
                        .font(.figtree(.semibold, size: 18))
                        .foregroundStyle(.white)
                }
            }
            .buttonStyle(HapticButtonStyle())

            Button {
                dismiss()
            } label: {
                Text("Not now".localized)
                    .font(.figtree(.semibold, size: 18))
                    .foregroundStyle(Color(hex: "#969DA3"))
                    .frame(height: 53)
            }
            .buttonStyle(HapticButtonStyle())

        }
        .padding(20)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .foregroundStyle(Color(hex: "#FBFDFF"))
        )
        .padding(.horizontal, 30)
    }
    
    private func openAppStoreForRating() {

        if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
            SKStoreReviewController.requestReview(in: scene)
        }
        
         if let url = URL(string: "itms-apps:itunes.apple.com/us/app/apple-store/id\(Config.appID)?action=write-review") {
            UIApplication.shared.open(url)
        }
    }
}

#Preview {
    RateAppView()
}

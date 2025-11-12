
import Foundation
import SwiftUI

enum TabBarItems {
    case asisstant
    case music
    case recorder
    case settings
}

struct MainTabView: View {
     @Binding var tabBarIndex: TabBarItems
    
    var body: some View {
        HStack(spacing: 10) {
            TabCell(imageName: "tab0", label: "asisstant", .asisstant)
            TabCell(imageName: "tab1", label: "music", .music)
            TabCell(imageName: "tab2", label: "recorder", .recorder)
            TabCell(imageName: "tab3", label: "settings", .settings)

        }
        .padding(.horizontal, 10)
        .padding(.bottom, 30)
        .frame(maxWidth: .infinity, maxHeight: 100)
        .background(
            VStack(spacing: 0) {
                Color(hex: "#DFE2E5")
                    .ignoresSafeArea()
                    .frame(height: 1)
                Color(hex: "#FBFDFF").ignoresSafeArea()
            }
        )
    }
    
    @ViewBuilder func TabCell(imageName: String, label: String, _ tabIndex: TabBarItems) -> some View {
        Button {
            withAnimation {
                tabBarIndex = tabIndex
             }
        } label: {
            VStack(spacing: 3) {
                SwiftUI.Image((tabIndex == .settings && tabBarIndex == .settings) ? "settingsSelected" : imageName)
                    .renderingMode((tabIndex == .settings) ? .original : .template)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 23, maxHeight: 23)
                    .foregroundStyle((tabBarIndex == tabIndex) ? Color(hex: "#3795FB") : Color(hex: "#969DA3"))
                
                Text(label.localized)
                    .foregroundStyle((tabBarIndex == tabIndex) ? Color(hex: "#3795FB") : Color(hex: "#969DA3"))
                    .font(.figtree(.semibold, size: 13))
                
            }
        }
        .buttonStyle(HapticButtonStyle())
        .frame(maxWidth: .infinity)
    }
}

struct TabView: View {
    @State var tabBarIndex: TabBarItems = .asisstant

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tabBarIndex {
                case .asisstant:
                    AsisstantView(
                        isActiveTab: Binding(
                            get: { tabBarIndex == .asisstant },
                            set: { _ in }
                        )
                    )
                case .music:
                    MusicView()
                case .recorder:
                    RecorderView()
                case .settings:
                    SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(hex: "#FBFDFF").ignoresSafeArea())

            MainTabView(tabBarIndex: $tabBarIndex)
        }
        .edgesIgnoringSafeArea(.bottom)
        .navigationBarBackButtonHidden()
    }
}

struct MainTabView_Previews: PreviewProvider {
    static var previews: some View {
        TabView()
    }
}


import SwiftUI

struct RecorderView: View {
    @StateObject private var viewModel = RecorderViewModel()
    @StateObject private var subscriptionManager = SubscriptionManager.shared
    @State private var isShowingSubscription = false
    
    var body: some View {
        ZStack {
            back
            VStack {
                topView
                
                ScrollView {
                    VStack {
                        startPauseView
                        if viewModel.recorderStatus == 0 {
                            tapToRecordView
                        } else {
                            recordingView
                        }
                        
                        if !viewModel.recordings.isEmpty {
                            RecordsHistoryView(isRecorderBottom: true)
                                .padding(.bottom, 100)
                        }
                    }
                    .padding(.bottom, 90)
                }
            }
            if viewModel.isSavingRecording {
                Color.black.opacity(0.5)
                    .ignoresSafeArea()
                
                saveAlert
            }
        }
    }
    
    private var back: some View {
        Color(hex: "#FBFDFF")
            .ignoresSafeArea()
    }
    
    private var topView: some View {
        HStack {
            Text("Recorder".localized)
                .font(.figtree(.bold, size: 28))
                .foregroundStyle(Color(hex: "#010A13"))
            Spacer()
        }
        .padding(.horizontal)
    }
    
    private var startPauseView: some View {
        ZStack {
            Button {
                if subscriptionManager.isSubscribed {
                    viewModel.toggleRecording()
                } else {
                    NavigationManager.shared.push(OnboardingView(currentIndex: 4, isDismissAllowed: true))
                }
            } label: {
                    Image((viewModel.recorderStatus == 0) ? .dictofonShadowed : ((viewModel.recorderStatus == 1) ? .pauseShadowed : .playShadowed))
                        .resizable()
                        .scaledToFit()
                        .padding(30)
            }
            .buttonStyle(HapticButtonStyle())

        }
        .padding(.top, (viewModel.recordings.isEmpty && viewModel.recorderStatus == 0)  ? 40 : 0)
    }
    
    private var tapToRecordView: some View {
        Image(.tapToRecord)
            .resizable()
            .scaledToFill()
            .frame(width: 185, height: 52, alignment: .center)
            .overlay(alignment: .bottom) {
                Text("Tap to record Voice".localized)
                    .font(.figtree(.semibold, size: 18))
                    .foregroundStyle(Color(hex: "#969DA3"))
                    .padding(.bottom, 10)
            }
            .padding(.top, -50)
    }
    
    private var recordingView: some View {
        VStack(spacing: 25) {
            HStack(spacing: 2) {
                ForEach(0..<32, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 1)
                        .fill(Color(hex: "#3795FB"))
                        .frame(height: CGFloat(viewModel.audioLevels[index] * 64))
                        .animation(.easeInOut(duration: 0.1), value: viewModel.audioLevels[index])
                }
            }
            .frame(height: 64)
            
            HStack(spacing: 8) {
                Circle()
                    .foregroundStyle(Color(hex: "#3795FB"))
                    .frame(width: 10, height: 10, alignment: .center)
                    .opacity(viewModel.recorderStatus == 1 ? 1 : 0.3)
                    .animation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true), value: viewModel.recorderStatus == 1)
                Text(viewModel.formatTime(viewModel.recordingTime))
                    .font(.figtree(.semibold, size: 40))
                    .foregroundStyle(Color(hex: "#010A13"))
            }
            
            if viewModel.recorderStatus == 2 {
                HStack {
                    Button(action: {
                        viewModel.cancelRecording()
                    }) {
                        Text("Cancel".localized)
                            .foregroundStyle(Color(hex: "#3795FB"))
                            .font(.figtree(.semibold, size: 18))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 20)
                            .foregroundColor(.blue)
                            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color(hex: "#3795FB"), lineWidth: 2).frame(height: 62))
                    }
                    .buttonStyle(HapticButtonStyle())

                    Button(action: {
                        viewModel.isSavingRecording = true
                        
                    }) {
                        ZStack {
                            LinearGradient.appBlueGradient
                                .clipShape(RoundedRectangle(cornerRadius: 20))
                                .shadow(color: Color(hex: "#1977DD").opacity(0.25), radius: 10, x: 5, y: 5)
                            Text(" Save ".localized)
                                .foregroundStyle(.white)
                                .font(.figtree(.semibold, size: 18))
                        }
                        .frame(height: 62)
                    }
                    .buttonStyle(HapticButtonStyle())

                }
                .padding()
            }
        }
    }
    
    private var saveAlert: some View {
        VStack(spacing: 15) {
            Text("Rename audio".localized)
                .foregroundStyle(Color(hex: "#000000"))
                .font(.system(size: 17, weight: .semibold))
            
            TextField(text: $viewModel.recordingName, prompt: Text("Enter name".localized).foregroundColor(.gray), label: {})
                .foregroundStyle(Color(hex: "#010A13"))
                .font(.system(size: 17, weight: .regular))
                .padding(.horizontal, 10)
                .background(
                    RoundedRectangle(cornerRadius: 5)
                        .foregroundStyle(.white)
                )
            Divider()
                .background(Color(hex: "#808080").opacity(0.55))
                .padding(.horizontal, -20)
            Button {
                viewModel.saveRecording()
            } label: {
                Text("Rename".localized)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color(hex: "#007AFF"))
            }
            .buttonStyle(HapticButtonStyle())

        }
        .padding()
        .background(
            Color(hex: "#B3B3B3").opacity(0.82)
                .clipShape(RoundedRectangle(cornerRadius: 14))
        )
        .padding(.horizontal, 40)
        .sheet(isPresented: $isShowingSubscription) {
            OnboardingView(currentIndex: 4, isDismissAllowed: true)
        }
    }
}

#Preview {
    RecorderView()
}

import SwiftUI

struct SegmentedProgressView: View {
    var totalSegments: Int = 10
    var progress: CGFloat = 0.15
    
    private let activeColor = Color(hex: "#3795FB")
    private let inactiveColor = Color(hex: "#DDE0E3")
    
    var body: some View {
        let horizontalPadding: CGFloat = 20
        let spacing: CGFloat = 4
        let totalSpacing = spacing * CGFloat(totalSegments - 1)
        let totalAvailableWidth = UIScreen.main.bounds.width - (horizontalPadding * 2) - totalSpacing
        let segmentWidth = totalAvailableWidth / CGFloat(totalSegments)
        
        HStack(spacing: spacing) {
            ForEach(0..<totalSegments, id: \.self) { index in
                segmentView(for: index)
                    .frame(width: segmentWidth, height: 12)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            }
        }
        .padding(.horizontal, horizontalPadding)
        .padding(.vertical, 10)
        .animation(.easeInOut(duration: 0.25), value: progress)
    }
    
    @ViewBuilder
    private func segmentView(for index: Int) -> some View {
        let fillLevel = progress * CGFloat(totalSegments)
        let fullIndex = Int(fillLevel)
        let remainder = fillLevel - CGFloat(fullIndex)
        
        if index < fullIndex {
            RoundedRectangle(cornerRadius: 0)
                .foregroundStyle(activeColor)
        } else if index == fullIndex && remainder > 0 {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    inactiveColor
                    activeColor
                        .frame(width: geometry.size.width * remainder)
                        .animation(.easeInOut(duration: 0.25), value: remainder)
                }
            }
        } else {
            RoundedRectangle(cornerRadius: 0)
                .foregroundStyle(inactiveColor)
        }
    }
}

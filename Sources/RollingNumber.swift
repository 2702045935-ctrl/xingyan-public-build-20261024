import SwiftUI

struct RollingNumber: View {
    let value: Int
    var font: Font = .system(size: 17, weight: .semibold)
    var color: Color = C.label

    var height: CGFloat = 20

    private var digits: [Int] {
        String(max(0, value)).compactMap { $0.wholeNumberValue }
    }

    var body: some View {
        RollingValueText(
            text: digits.map(String.init).joined(),
            font: font,
            color: color,
            height: height
        )
    }
}

struct RollingValueText: View {
    let text: String
    let font: Font
    let color: Color
    let height: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var previous = ""
    @State private var current = ""
    @State private var rolled = true

    var body: some View {
        ZStack {
            Text(previous)
                .offset(y: rolled ? -height : 0)
                .opacity(rolled ? 0 : 1)
            Text(current)
                .offset(y: rolled ? 0 : height)
                .opacity(rolled ? 1 : 0.45)
        }
        .font(font)
        .monospacedDigit()
        .foregroundColor(color)
        .frame(minWidth: 0)
        .frame(height: height)
        .clipped()
        .accessibilityLabel(text)
        .onAppear {
            current = text
            previous = text
            rolled = true
        }
        .onChange(of: text) { next in
            guard next != current else { return }
            previous = current
            current = next
            guard !reduceMotion else {
                rolled = true
                return
            }
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                rolled = false
            }
            DispatchQueue.main.async {
                withAnimation(.spring(response: 0.30, dampingFraction: 0.86)) {
                    rolled = true
                }
            }
        }
    }
}

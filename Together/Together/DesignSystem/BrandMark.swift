import SwiftUI

struct BrandMark: View {
    enum Style {
        case large
        case inline
    }

    var style: Style = .inline

    var body: some View {
        switch style {
        case .large:
            VStack(spacing: 16) {
                logo.frame(width: 140, height: 140)
                wordmark.font(.system(.largeTitle, design: .serif).italic())
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Together")
        case .inline:
            HStack(spacing: 8) {
                logo.frame(width: 28, height: 28)
                Divider().frame(height: 24)
                wordmark.font(.system(.headline, design: .serif).weight(.semibold))
            }
            .fixedSize()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Together")
        }
    }

    private var logo: some View {
        Image("Logo")
            .resizable()
            .scaledToFit()
            .foregroundStyle(.primary)
    }

    private var wordmark: some View {
        Text("Together")
    }
}

#Preview {
    VStack(spacing: 40) {
        BrandMark(style: .large)
        BrandMark(style: .inline)
    }
}

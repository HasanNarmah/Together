import SwiftUI

extension PlaceKind {
    var tint: Color {
        switch self {
        case .unsafe: .red
        case .shelter: .green
        case .reliefCentre: .orange
        case .medical: .pink
        case .government: .indigo
        }
    }
}

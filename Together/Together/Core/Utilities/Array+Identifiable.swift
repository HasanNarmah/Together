extension Array where Element: Identifiable {
    /// Replaces the element with the same identifier, if present.
    mutating func replace(_ element: Element) {
        guard let index = firstIndex(where: { $0.id == element.id }) else { return }
        self[index] = element
    }
}

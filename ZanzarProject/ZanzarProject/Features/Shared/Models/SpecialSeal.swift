/// A stamp that belongs to one place instead of a category: the exception to the backend's `stamp_<category>`.
nonisolated enum SpecialSeal: String, Sendable {
    case macro = "stamp_macro"

    var imageName: String { "SpecialSealMacro" }

    var titleKey: String { "seal.macro.title" }

    /// Category of the place that grants it, for the screens that filter seals by category.
    var category: ZanzarPlaceCategory { .curiosity }
}

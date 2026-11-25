import Foundation

/// Surface-pattern repeat systems — how copies of a tile are laid out on the
/// plane. The first four are lattice offsets; ogee and scallop are shaped cells.
public enum RepeatType: String, CaseIterable, Sendable, Identifiable {
    case straight
    case halfDrop
    case halfBrick
    case diamond
    case ogee
    case scallop

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .straight: "Straight"
        case .halfDrop: "Half-drop"
        case .halfBrick: "Half-brick"
        case .diamond: "Diamond"
        case .ogee: "Ogee (beta)"
        case .scallop: "Scallop (beta)"
        }
    }

    /// Shaped cells mask the tile into an interlocking, non-rectangular shape.
    public var isShaped: Bool {
        self == .ogee || self == .scallop
    }
}

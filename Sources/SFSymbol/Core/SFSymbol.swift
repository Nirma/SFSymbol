//
//  SFSymbol.swift
//  SFSymbol
//
//  SFSymbol is released under the MIT license. See LICENSE for details.
//

/// Something that names exactly one SF Symbol, with its metadata.
///
/// ``SFSymbol``, family members such as `SFSymbol.Airplane`, and family roots such as `SFSymbol.airplane`
/// all conform, so availability checks and metadata work the same on each.
public protocol SFSymbolConvertible: SymbolImage, Hashable, Sendable {
    /// This symbol as a plain ``SFSymbol``, for mixing symbols from different families.
    var symbol: SFSymbol { get }
}

public extension SFSymbolConvertible {
    /// Everything the SF Symbols app knows about this symbol.
    var metadata: SFSymbolMetadata {
        SFSymbolCatalog.shared.metadata(for: rawValue)
    }

    /// The release that introduced this symbol.
    var introduced: SFSymbolRelease {
        metadata.introduced
    }

    /// The first version of `platform` that includes this symbol.
    func minimumVersion(for platform: SFSymbolPlatform) -> SFSymbolVersion {
        metadata.introduced.minimumVersion(for: platform)
    }

    /// Whether this symbol can be shown on every one of `systems`, such as `isAvailable(in: .iOS(17), .macOS(14))`.
    func isAvailable(in systems: SFSymbolOSVersion...) -> Bool {
        SFSymbolCatalog.shared.isAvailable(rawValue, in: systems)
    }

    /// Whether this symbol can be shown on the OS the code is running on.
    var isAvailableOnCurrentOS: Bool {
        SFSymbolCatalog.shared.isAvailable(rawValue, in: [.current])
    }

    /// The new name, if Apple renamed this symbol.
    var renamedTo: SFSymbol? {
        metadata.renamedTo.map(SFSymbol.init(unchecked:))
    }
}

/// Any SF Symbol, identified by its name.
///
/// Reach symbols through their family, such as `SFSymbol.airplane` or `SFSymbol.airplane.departure`,
/// or iterate over the whole catalog:
///
/// ```swift
/// SFSymbol.allCases                              // every symbol
/// SFSymbol.allSymbols(availableIn: .iOS(17))     // every symbol an iOS 17 app can show
/// ```
public struct SFSymbol: SFSymbolConvertible, CaseIterable, Identifiable, Codable, CustomStringConvertible {
    public let rawValue: String

    /// The symbol with this name, or `nil` if the SF Symbols catalog has no such symbol.
    public init?(rawValue: String) {
        guard SFSymbolCatalog.shared.contains(rawValue) else { return nil }
        self.rawValue = rawValue
    }

    init(unchecked rawValue: String) {
        self.rawValue = rawValue
    }

    public var symbol: SFSymbol { self }
    public var id: String { rawValue }
    public var description: String { rawValue }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let name = try container.decode(String.self)
        guard let symbol = SFSymbol(rawValue: name) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "\(name) is not an SF Symbol")
        }
        self = symbol
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

// MARK: - The whole catalog

public extension SFSymbol {
    /// Every symbol in the catalog, sorted by name, whatever OS it needs.
    ///
    /// This includes renamed symbols and localized variants such as `character.book.closed.ja`.
    /// Use ``allSymbols(availableIn:)-(SFSymbolOSVersion...)`` for the symbols a given OS can show.
    static var allCases: [SFSymbol] {
        SFSymbolCatalog.shared.all
    }

    /// Every symbol that can be shown on all of `systems`.
    ///
    /// ```swift
    /// SFSymbol.allSymbols(availableIn: .iOS(17))
    /// SFSymbol.allSymbols(availableIn: .iOS(17), .macOS(14))   // must work on both
    /// ```
    ///
    /// Localized variants are left out, because the system picks them automatically.
    /// A renamed symbol appears once: under its new name if that name works on every one of `systems`,
    /// otherwise under its old name.
    static func allSymbols(availableIn systems: SFSymbolOSVersion...) -> [SFSymbol] {
        allSymbols(availableIn: systems)
    }

    /// Every symbol that can be shown on all of `systems`.
    static func allSymbols(availableIn systems: [SFSymbolOSVersion]) -> [SFSymbol] {
        SFSymbolCatalog.shared.filter(SFSymbolCatalog.shared.selectable, availableIn: systems)
    }

    /// Every symbol that can be shown on the OS the code is running on.
    static var availableSymbols: [SFSymbol] {
        allSymbols(availableIn: [.current])
    }

    /// The symbols that first appeared in exactly `system`, such as everything new in iOS 18.
    static func allSymbols(introducedIn system: SFSymbolOSVersion) -> [SFSymbol] {
        SFSymbolCatalog.shared.selectable.filter {
            $0.metadata.minimumVersion(for: system.platform) == system.version
        }
    }

    /// The symbols introduced in `release`.
    static func allSymbols(introducedIn release: SFSymbolRelease) -> [SFSymbol] {
        SFSymbolCatalog.shared.selectable.filter { $0.metadata.introduced == release }
    }

    /// The symbols in an SF Symbols app category.
    static func allSymbols(in category: SFSymbolCategory) -> [SFSymbol] {
        SFSymbolCatalog.shared.selectable.filter { $0.metadata.categories.contains(category) }
    }

    /// The symbols whose name or search keywords contain `query`, ignoring case.
    static func search(_ query: String) -> [SFSymbol] {
        let query = query.lowercased().trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return [] }
        return SFSymbolCatalog.shared.selectable.filter { symbol in
            symbol.rawValue.contains(query) || symbol.metadata.keywords.contains { $0.lowercased().contains(query) }
        }
    }
}

public extension SFSymbol.Family {
    /// The family's name, such as `"airplane"`.
    var name: String { rawValue }

    /// Every symbol in the family, including renamed ones but not localized variants.
    var allSymbols: [SFSymbol] {
        SFSymbolCatalog.shared.membersByFamily[rawValue] ?? []
    }
}

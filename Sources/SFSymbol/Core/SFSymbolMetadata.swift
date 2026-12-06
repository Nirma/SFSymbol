//
//  SFSymbolMetadata.swift
//  SFSymbol
//
//  SFSymbol is released under the MIT license. See LICENSE for details.
//

/// Everything the SF Symbols app knows about one symbol.
public struct SFSymbolMetadata: Hashable, Sendable {
    /// The symbol's name, such as `"airplane.departure"`.
    public let name: String

    /// The release that introduced the symbol, with its minimum OS versions.
    public let introduced: SFSymbolRelease

    /// The SF Symbols app categories the symbol appears in.
    public let categories: Set<SFSymbolCategory>

    /// Extra search terms the SF Symbols app matches this symbol on.
    public let keywords: [String]

    /// The release in which each rendering mode became available for this symbol.
    public let renderingModes: [SFSymbolRenderingMode: SFSymbolRelease]

    /// Whether the symbol responds to variable values, such as `Image(systemName:variableValue:)`.
    public let supportsVariableValue: Bool

    /// The symbol this one is a variant of, such as `"cabinet"` for `"cabinet.fill"`.
    public let baseSymbol: String?

    /// Names this symbol had in earlier releases.
    public let previousNames: [String]

    /// The new name, if Apple renamed this symbol. The old name keeps working on every OS.
    public let renamedTo: String?

    /// Script or locale suffixes of this symbol's localized variants, such as `["ar", "hi", "rtl"]`.
    /// The system picks the right variant automatically from the base name.
    public let localizedVariants: [String]

    /// For a localized variant such as `"character.book.closed.ja"`, the base symbol it localizes.
    public let localizationOf: String?

    /// The first component of the name, such as `"airplane"`.
    public var family: String {
        String(name.split(separator: ".", maxSplits: 1).first ?? Substring(name))
    }

    /// Whether this is a script or locale-specific variant of another symbol.
    public var isLocalizedVariant: Bool { localizationOf != nil }

    /// Whether Apple renamed this symbol.
    public var isRenamed: Bool { renamedTo != nil }

    /// The first version of `platform` that includes the symbol.
    public func minimumVersion(for platform: SFSymbolPlatform) -> SFSymbolVersion {
        introduced.minimumVersion(for: platform)
    }
}

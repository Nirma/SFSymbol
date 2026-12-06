//
//  SFSymbolFamily.swift
//  SFSymbol
//
//  SFSymbol is released under the MIT license. See LICENSE for details.
//

/// A family of symbols that share a first name component, such as `SFSymbol.Airplane`
/// for `airplane`, `airplane.circle`, `airplane.departure`, and so on.
///
/// Each member is a static property of the family type. You usually reach them through the
/// family's root, `SFSymbol.airplane.departure`, which also works as the plain `airplane` symbol.
public protocol SFSymbolFamily: SFSymbolConvertible, CaseIterable where AllCases == [Self] {
    /// The family's name, such as `"airplane"`.
    static var name: String { get }
}

public extension SFSymbolFamily {
    var symbol: SFSymbol { SFSymbol(unchecked: rawValue) }

    /// The family members that can be shown on all of `systems`.
    static func allSymbols(availableIn systems: SFSymbolOSVersion...) -> [Self] {
        allSymbols(availableIn: systems)
    }

    /// The family members that can be shown on all of `systems`.
    static func allSymbols(availableIn systems: [SFSymbolOSVersion]) -> [Self] {
        SFSymbolCatalog.shared.filter(allCases, availableIn: systems)
    }

    /// The family members that can be shown on the OS the code is running on.
    static var availableSymbols: [Self] {
        allSymbols(availableIn: [.current])
    }

    /// Whether `name` is a member of this family.
    static func isMember(_ name: String) -> Bool {
        SFSymbolCatalog.shared.contains(name)
            && (name == Self.name || name.hasPrefix(Self.name + "."))
            && SFSymbolCatalog.shared.metadata(for: name).localizationOf == nil
    }
}

/// The entry point of a family whose name is itself a symbol, such as `SFSymbol.airplane`.
///
/// It *is* the plain symbol (`SFSymbol.airplane.image` shows `airplane`) and it forwards to the
/// family's members (`SFSymbol.airplane.departure`), keeping their `@available` checks.
@dynamicMemberLookup
public struct SFSymbolFamilyRoot<Family: SFSymbolFamily>: SFSymbolConvertible {
    init() {}

    public init?(rawValue: String) {
        guard rawValue == Family.name else { return nil }
    }

    public var rawValue: String { Family.name }
    public var symbol: SFSymbol { SFSymbol(unchecked: Family.name) }

    /// Every symbol in the family, including the plain symbol itself.
    public var allCases: [Family] { Family.allCases }

    /// The family members that can be shown on all of `systems`.
    public func allSymbols(availableIn systems: SFSymbolOSVersion...) -> [Family] {
        Family.allSymbols(availableIn: systems)
    }

    /// The family members that can be shown on the OS the code is running on.
    public var availableSymbols: [Family] { Family.availableSymbols }

    public subscript(dynamicMember member: KeyPath<Family.Type, Family>) -> Family {
        Family.self[keyPath: member]
    }
}

/// The entry point of a family whose name is not a symbol on its own, such as `SFSymbol.aqi`
/// (only `aqi.low`, `aqi.medium`, … exist). It forwards to the members but has no image itself.
@dynamicMemberLookup
public struct SFSymbolFamilyNamespace<Family: SFSymbolFamily>: Hashable, Sendable {
    init() {}

    /// The family's name, such as `"aqi"`.
    public var name: String { Family.name }

    /// Every symbol in the family.
    public var allCases: [Family] { Family.allCases }

    /// The family members that can be shown on all of `systems`.
    public func allSymbols(availableIn systems: SFSymbolOSVersion...) -> [Family] {
        Family.allSymbols(availableIn: systems)
    }

    /// The family members that can be shown on the OS the code is running on.
    public var availableSymbols: [Family] { Family.availableSymbols }

    public subscript(dynamicMember member: KeyPath<Family.Type, Family>) -> Family {
        Family.self[keyPath: member]
    }
}

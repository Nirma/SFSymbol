//
//  SFSymbolRelease.swift
//  SFSymbol
//
//  SFSymbol is released under the MIT license. See LICENSE for details.
//

import Foundation

/// An operating system version, such as `17.0` or `14.2.1`.
public struct SFSymbolVersion: Hashable, Comparable, Sendable, CustomStringConvertible {
    public let major: Int
    public let minor: Int
    public let patch: Int

    public init(_ major: Int, _ minor: Int = 0, _ patch: Int = 0) {
        self.major = major
        self.minor = minor
        self.patch = patch
    }

    public init(_ version: OperatingSystemVersion) {
        self.init(version.majorVersion, version.minorVersion, version.patchVersion)
    }

    public var description: String {
        patch == 0 ? "\(major).\(minor)" : "\(major).\(minor).\(patch)"
    }

    public static func < (lhs: Self, rhs: Self) -> Bool {
        (lhs.major, lhs.minor, lhs.patch) < (rhs.major, rhs.minor, rhs.patch)
    }
}

/// The platforms SF Symbols ships on.
public enum SFSymbolPlatform: String, CaseIterable, Hashable, Sendable, CustomStringConvertible {
    case iOS
    case macOS
    case tvOS
    case watchOS
    case visionOS

    /// The platform this code is running on. Mac Catalyst counts as macOS, because the symbols come from the macOS release.
    public static var current: SFSymbolPlatform {
        #if os(macOS) || targetEnvironment(macCatalyst)
        .macOS
        #elseif os(tvOS)
        .tvOS
        #elseif os(watchOS)
        .watchOS
        #elseif os(visionOS)
        .visionOS
        #else
        .iOS
        #endif
    }

    public var description: String { rawValue }
}

/// A platform at a specific version, such as `.iOS(17)` or `.macOS(14, 2)`.
public struct SFSymbolOSVersion: Hashable, Sendable, CustomStringConvertible {
    public let platform: SFSymbolPlatform
    public let version: SFSymbolVersion

    public init(_ platform: SFSymbolPlatform, _ version: SFSymbolVersion) {
        self.platform = platform
        self.version = version
    }

    public static func iOS(_ major: Int, _ minor: Int = 0, _ patch: Int = 0) -> Self {
        Self(.iOS, SFSymbolVersion(major, minor, patch))
    }

    public static func macOS(_ major: Int, _ minor: Int = 0, _ patch: Int = 0) -> Self {
        Self(.macOS, SFSymbolVersion(major, minor, patch))
    }

    public static func tvOS(_ major: Int, _ minor: Int = 0, _ patch: Int = 0) -> Self {
        Self(.tvOS, SFSymbolVersion(major, minor, patch))
    }

    public static func watchOS(_ major: Int, _ minor: Int = 0, _ patch: Int = 0) -> Self {
        Self(.watchOS, SFSymbolVersion(major, minor, patch))
    }

    public static func visionOS(_ major: Int, _ minor: Int = 0, _ patch: Int = 0) -> Self {
        Self(.visionOS, SFSymbolVersion(major, minor, patch))
    }

    /// The operating system this code is running on.
    public static var current: SFSymbolOSVersion {
        Self(.current, SFSymbolVersion(ProcessInfo.processInfo.operatingSystemVersion))
    }

    public var description: String { "\(platform) \(version)" }
}

/// One SF Symbols release, with the minimum operating system versions that include its symbols.
///
/// Apple identifies releases by year (`"2024"`) and point release (`"2024.1"`).
/// Every release is listed in ``allCases``.
public struct SFSymbolRelease: Hashable, Comparable, Sendable, Identifiable, CustomStringConvertible {
    /// Apple's identifier for the release, such as `"2024.1"`.
    public let id: String
    public let iOS: SFSymbolVersion
    public let macOS: SFSymbolVersion
    public let tvOS: SFSymbolVersion
    public let watchOS: SFSymbolVersion
    public let visionOS: SFSymbolVersion

    init(id: String, iOS: SFSymbolVersion, macOS: SFSymbolVersion, tvOS: SFSymbolVersion,
         watchOS: SFSymbolVersion, visionOS: SFSymbolVersion) {
        self.id = id
        self.iOS = iOS
        self.macOS = macOS
        self.tvOS = tvOS
        self.watchOS = watchOS
        self.visionOS = visionOS
    }

    /// The release with Apple's identifier, such as `"2024.1"`.
    public init?(id: String) {
        guard let release = Self.allCases.first(where: { $0.id == id }) else { return nil }
        self = release
    }

    /// The first version of `platform` that includes symbols from this release.
    public func minimumVersion(for platform: SFSymbolPlatform) -> SFSymbolVersion {
        switch platform {
        case .iOS: iOS
        case .macOS: macOS
        case .tvOS: tvOS
        case .watchOS: watchOS
        case .visionOS: visionOS
        }
    }

    /// Whether `os` includes symbols from this release.
    public func isAvailable(in os: SFSymbolOSVersion) -> Bool {
        minimumVersion(for: os.platform) <= os.version
    }

    public var description: String {
        "SF Symbols \(id) (" + SFSymbolPlatform.allCases.map { "\($0) \(minimumVersion(for: $0))" }.joined(separator: ", ") + ")"
    }

    private var sortKey: (Int, Int) {
        let parts = id.split(separator: ".").compactMap { Int($0) }
        return (parts.first ?? 0, parts.count > 1 ? parts[1] : 0)
    }

    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.sortKey < rhs.sortKey
    }
}

/// The rendering modes whose availability Apple tracks per symbol.
///
/// Every symbol supports monochrome and palette rendering; hierarchical and multicolor support varies.
public enum SFSymbolRenderingMode: String, CaseIterable, Hashable, Sendable {
    case hierarchical
    case multicolor
}

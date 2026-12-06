#!/usr/bin/env swift
//
//  generate-symbols.swift
//  SFSymbol
//
//  Regenerates `Sources/SFSymbol/Generated` and `Sources/SFSymbol/Resources/symbols.json`
//  from the metadata Apple ships inside the SF Symbols app.
//
//  Usage (from the repository root):
//
//      swift Scripts/generate-symbols.swift
//      swift Scripts/generate-symbols.swift --metadata "/Applications/SF Symbols.app/Contents/Resources/Metadata"
//
//  Options:
//      --metadata <dir>     SF Symbols app metadata folder (name_availability.plist, …).
//                           Defaults to SF Symbols Beta.app, then SF Symbols.app.
//      --output <dir>       Package target folder. Defaults to Sources/SFSymbol.
//

import Foundation

// MARK: - Configuration

/// Deployment targets declared in Package.swift. Symbols at or below these never need `@available`.
let packageMinimums: [String: [Int]] = [
    "iOS": [15, 0], "macOS": [11, 0], "tvOS": [15, 0], "watchOS": [6, 0], "visionOS": [1, 0],
]
let platforms = ["iOS", "macOS", "tvOS", "watchOS", "visionOS"]

/// Suffixes Apple uses for script/locale-specific variants (e.g. `character.book.closed.ja`).
let localizationSuffixes: Set<String> = [
    "ar", "bn", "el", "gu", "he", "hi", "ja", "km", "kn", "ko", "ml", "mni", "mr", "my",
    "or", "pa", "ru", "rtl", "sat", "ta", "te", "th", "zh",
]

let swiftKeywords: Set<String> = [
    "associatedtype", "class", "deinit", "enum", "extension", "fileprivate", "func", "import", "init",
    "inout", "internal", "let", "open", "operator", "private", "precedencegroup", "protocol", "public",
    "rethrows", "static", "struct", "subscript", "typealias", "var", "break", "case", "catch", "continue",
    "default", "defer", "do", "else", "fallthrough", "for", "guard", "if", "in", "repeat", "return",
    "throw", "switch", "where", "while", "Any", "as", "await", "false", "is", "nil", "self", "Self",
    "super", "throws", "true", "try",
]

/// Names a generated member may not take, because the family type or its root already uses them.
let reservedMemberNames: Set<String> = [
    "name", "allCases", "allSymbols", "availableSymbols", "rawValue", "image", "symbol", "metadata",
    "introduced", "minimumVersion", "isAvailable", "isAvailableOnCurrentOS", "renamedTo",
    "hashValue", "hash", "description", "id", "init", "self", "Type", "Protocol", "label",
]

/// Static names on `SFSymbol` that a family accessor may not take.
let reservedAccessorNames: Set<String> = [
    "allCases", "allSymbols", "availableSymbols", "search", "metadataVersion", "sfSymbolsVersion",
    "init", "self", "Type", "Protocol", "Family", "ID", "AllCases",
]

// MARK: - Arguments

var arguments: [String: String] = [:]
do {
    var iterator = CommandLine.arguments.dropFirst().makeIterator()
    while let flag = iterator.next() {
        guard flag.hasPrefix("--"), let value = iterator.next() else {
            fail("Unexpected argument \(flag). See the header of this script for usage.")
        }
        arguments[String(flag.dropFirst(2))] = value
    }
}

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("error: \(message)\n".utf8))
    exit(1)
}

let fileManager = FileManager.default
let metadataDirectory: URL = {
    if let path = arguments["metadata"] { return URL(fileURLWithPath: path) }
    for app in ["SF Symbols Beta", "SF Symbols"] {
        let url = URL(fileURLWithPath: "/Applications/\(app).app/Contents/Resources/Metadata")
        if fileManager.fileExists(atPath: url.appendingPathComponent("name_availability.plist").path) { return url }
    }
    fail("Could not find the SF Symbols app. Install it from https://developer.apple.com/sf-symbols/ or pass --metadata.")
}()
let outputDirectory = URL(fileURLWithPath: arguments["output"] ?? "Sources/SFSymbol")

// MARK: - Loading

func dictionary(_ url: URL) -> [String: Any] {
    guard let value = NSDictionary(contentsOf: url) as? [String: Any] else { fail("Could not read \(url.path)") }
    return value
}

func optionalDictionary(_ url: URL) -> [String: Any] {
    fileManager.fileExists(atPath: url.path) ? dictionary(url) : [:]
}

func array(_ url: URL) -> [Any] {
    guard let value = NSArray(contentsOf: url) as? [Any] else { fail("Could not read \(url.path)") }
    return value
}

let availability = dictionary(metadataDirectory.appendingPathComponent("name_availability.plist"))
guard let introducedByName = availability["symbols"] as? [String: String],
      let releaseTable = availability["year_to_release"] as? [String: [String: String]]
else { fail("Unexpected format of name_availability.plist") }

let layersets = (dictionary(metadataDirectory.appendingPathComponent("layerset_availability.plist"))["symbols"]
    as? [String: [String: String]]) ?? [:]
let symbolCategories = dictionary(metadataDirectory.appendingPathComponent("symbol_categories.plist"))
    as? [String: [String]] ?? [:]
let categoryList = array(metadataDirectory.appendingPathComponent("categories.plist")) as? [[String: String]] ?? []
let searchKeywords = dictionary(metadataDirectory.appendingPathComponent("symbol_search.plist")) as? [String: [String]] ?? [:]
let nameAliases = dictionary(metadataDirectory.appendingPathComponent("name_aliases.strings")) as? [String: String] ?? [:]
let legacyAliases = optionalDictionary(metadataDirectory.appendingPathComponent("legacy_aliases.strings")) as? [String: String] ?? [:]
let baseSymbolsMap: [String: [String]] = {
    let url = metadataDirectory.appendingPathComponent("base_symbols_map.json")
    guard let data = try? Data(contentsOf: url),
          let value = try? JSONSerialization.jsonObject(with: data) as? [String: [String]] else { return [:] }
    return value
}()
let appVersion: String = {
    let info = metadataDirectory.deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Info.plist")
    return (NSDictionary(contentsOf: info)?["CFBundleShortVersionString"] as? String) ?? "unknown"
}()

// MARK: - Releases

struct Release {
    let id: String
    let versions: [String: [Int]]

    var year: Int { Int(id.split(separator: ".")[0])! }
    var revision: Int { id.contains(".") ? Int(id.split(separator: ".")[1])! : 0 }
    var swiftName: String { "release" + id.replacingOccurrences(of: ".", with: "_") }

    func version(_ platform: String) -> [Int] { versions[platform]! }

    /// Whether a symbol from this release needs an `@available` attribute in this package.
    var needsAvailability: Bool {
        platforms.contains { packageMinimums[$0]!.lexicographicallyPrecedes(version($0)) }
    }
}

func parseVersion(_ string: String) -> [Int] {
    var parts = string.split(separator: ".").map { Int($0)! }
    while parts.count < 2 { parts.append(0) }
    return parts
}

func versionString(_ version: [Int]) -> String {
    version.count > 2 && version[2] != 0 ? version.map(String.init).joined(separator: ".") : "\(version[0]).\(version[1])"
}

let releases: [String: Release] = releaseTable.reduce(into: [:]) { result, entry in
    var versions: [String: [Int]] = [:]
    for platform in platforms {
        guard let value = entry.value[platform] else { fail("Release \(entry.key) has no \(platform) version") }
        versions[platform] = parseVersion(value)
    }
    result[entry.key] = Release(id: entry.key, versions: versions)
}
let sortedReleases = releases.values.sorted { ($0.year, $0.revision) < ($1.year, $1.revision) }

func releaseOf(_ name: String) -> Release {
    guard let id = introducedByName[name], let release = releases[id] else { fail("No release for \(name)") }
    return release
}

func osList(_ release: Release) -> String {
    platforms.map { "\($0) \(versionString(release.version($0)))" }.joined(separator: " · ")
}

// MARK: - Categories

struct Category {
    let key: String
    let label: String
    let icon: String
    var swiftName: String { identifier(key) }
}

let categories: [Category] = {
    var list = categoryList.compactMap { entry -> Category? in
        guard let key = entry["key"], key != "all" else { return nil }
        return Category(key: key, label: entry["label"] ?? key, icon: entry["icon"] ?? "")
    }
    let known = Set(list.map(\.key))
    for key in Set(symbolCategories.values.joined()).subtracting(known).sorted() {
        list.append(Category(key: key, label: key.capitalized, icon: ""))
    }
    return list
}()
let categoryLabels = Dictionary(uniqueKeysWithValues: categories.map { ($0.key, $0.label) })

// MARK: - Names

func identifier(_ raw: String) -> String {
    swiftKeywords.contains(raw) ? "`\(raw)`" : raw
}

func isLocalizedVariant(_ name: String) -> Bool {
    guard let dot = name.lastIndex(of: ".") else { return false }
    let suffix = String(name[name.index(after: dot)...])
    return localizationSuffixes.contains(suffix) && introducedByName[String(name[..<dot])] != nil
}

func localizationBase(_ name: String) -> String { String(name[..<name.lastIndex(of: ".")!]) }

func familyName(of name: String) -> String { String(name.split(separator: ".", maxSplits: 1)[0]) }

func typeName(ofFamily family: String) -> String {
    family.first!.isNumber ? "Number" + family : family.prefix(1).uppercased() + family.dropFirst()
}

func accessorName(ofFamily family: String) -> String {
    family.first!.isNumber ? "number" + family : family
}

/// `airplane.up.forward.app.fill` in family `airplane` → `upForwardAppFill`.
func memberName(of name: String, family: String) -> String {
    let segments = name.split(separator: ".").dropFirst().map(String.init)
    var result = segments.enumerated().map { index, segment in
        index == 0 ? segment : segment.prefix(1).uppercased() + segment.dropFirst()
    }.joined()
    if result.first!.isNumber { result = "_" + result }
    if reservedMemberNames.contains(result) { result += "Symbol" }
    return result
}

let allNames = introducedByName.keys.sorted()
let localizedNames = allNames.filter(isLocalizedVariant)
let localizedSet = Set(localizedNames)
let memberNames = allNames.filter { !localizedSet.contains($0) }

/// Renamed symbols: old name → new name, only when both are real symbols.
let renames: [String: String] = nameAliases.filter { introducedByName[$0.key] != nil && introducedByName[$0.value] != nil && $0.key != $0.value }
var previousNames: [String: Set<String>] = [:]
for (old, new) in nameAliases where introducedByName[new] != nil { previousNames[new, default: []].insert(old) }
for (old, new) in legacyAliases where introducedByName[new] != nil && introducedByName[old] == nil {
    previousNames[new, default: []].insert(old)
}
var localizedVariants: [String: [String]] = [:]
for name in localizedNames {
    localizedVariants[localizationBase(name), default: []].append(String(name.split(separator: ".").last!))
}
var baseSymbol: [String: String] = [:]
for (base, derived) in baseSymbolsMap where introducedByName[base] != nil {
    for name in derived where introducedByName[name] != nil && name != base { baseSymbol[name] = base }
}

let families: [String: [String]] = Dictionary(grouping: memberNames, by: familyName)
let familyKeys = families.keys.sorted()

// Validate naming before writing anything.
do {
    var typeNames: [String: String] = [:]
    for family in familyKeys {
        let type = typeName(ofFamily: family)
        if let other = typeNames[type.lowercased()] { fail("Families \(other) and \(family) map to the same type name") }
        typeNames[type.lowercased()] = family
        if reservedAccessorNames.contains(accessorName(ofFamily: family)) || reservedAccessorNames.contains(type) {
            fail("Family \(family) collides with an SFSymbol API name")
        }
        var seen: [String: String] = [:]
        for name in families[family]! where name != family {
            let member = memberName(of: name, family: family)
            if let other = seen[member] { fail("\(other) and \(name) both map to member \(member)") }
            seen[member] = name
        }
    }
}

/// How to refer to a symbol in Swift, e.g. `SFSymbol.airplane.departure`.
func swiftReference(_ name: String) -> String {
    let family = familyName(of: name)
    let accessor = "SFSymbol." + accessorName(ofFamily: family)
    return name == family ? accessor : accessor + "." + memberName(of: name, family: family).replacingOccurrences(of: "`", with: "")
}

// MARK: - Doc comments

func docComment(for name: String, indent: String) -> String {
    let release = releaseOf(name)
    var lines: [String] = []
    lines.append("`\(name)` — \(osList(release))")
    var details: [String] = []
    details.append("- Introduced: SF Symbols release \(release.id)")
    if let new = renames[name] {
        details.append("- Renamed: use `\(new)` (`\(swiftReference(new))`) where \(osList(releaseOf(new))) is available")
    }
    let categoryNames = (symbolCategories[name] ?? []).compactMap { categoryLabels[$0] }
    if !categoryNames.isEmpty { details.append("- Categories: " + categoryNames.joined(separator: ", ")) }
    if let keywords = searchKeywords[name], !keywords.isEmpty { details.append("- Keywords: " + keywords.joined(separator: ", ")) }
    for (mode, id) in (layersets[name] ?? [:]).sorted(by: { $0.key < $1.key }) {
        guard let modeRelease = releases[id] else { continue }
        details.append("- \(mode.capitalized) rendering: \(osList(modeRelease))")
    }
    if symbolCategories[name]?.contains("variable") == true { details.append("- Supports variable values") }
    if let base = baseSymbol[name] { details.append("- Base symbol: `\(base)`") }
    if let old = previousNames[name], !old.isEmpty {
        details.append("- Previously named: " + old.sorted().map { "`\($0)`" }.joined(separator: ", "))
    }
    if let variants = localizedVariants[name] { details.append("- Localized variants: " + variants.sorted().joined(separator: ", ")) }
    lines.append("")
    lines.append(contentsOf: details)
    return lines.map { "\(indent)///" + ($0.isEmpty ? "" : " " + $0) }.joined(separator: "\n")
}

func availabilityAttributes(for name: String, indent: String) -> [String] {
    var attributes: [String] = []
    let release = releaseOf(name)
    if release.needsAvailability {
        let list = platforms.map { "\($0) \(versionString(release.version($0)))" }.joined(separator: ", ")
        attributes.append("\(indent)@available(\(list), *)")
    }
    if let new = renames[name] {
        let target = releaseOf(new)
        let message = "Renamed to \\\"\(new)\\\" (\(swiftReference(new)))"
        for platform in platforms {
            attributes.append("\(indent)@available(\(platform), deprecated: \(versionString(target.version(platform))), message: \"\(message)\")")
        }
    }
    return attributes
}

// MARK: - Writing

let header = """
//
//  Generated by Scripts/generate-symbols.swift from SF Symbols \(appVersion) (metadata release \(sortedReleases.last!.id)).
//  DO NOT EDIT. Run `swift Scripts/generate-symbols.swift` to regenerate.
//
//  SFSymbol is released under the MIT license. See LICENSE for details.
//


"""

func write(_ contents: String, to relativePath: String) {
    let url = outputDirectory.appendingPathComponent(relativePath)
    try! fileManager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try! contents.write(to: url, atomically: true, encoding: .utf8)
}

let generatedDirectory = outputDirectory.appendingPathComponent("Generated")
try? fileManager.removeItem(at: generatedDirectory)

// Releases
do {
    var out = header + "extension SFSymbolRelease: CaseIterable {\n"
    for release in sortedReleases {
        let args = platforms.map { p -> String in
            let v = release.version(p)
            return "\(p): SFSymbolVersion(\(v.map(String.init).joined(separator: ", ")))"
        }.joined(separator: ", ")
        out += "    /// SF Symbols release \(release.id): \(osList(release))\n"
        out += "    public static let \(release.swiftName) = SFSymbolRelease(id: \"\(release.id)\", \(args))\n\n"
    }
    out += "    /// Every SF Symbols release, oldest first.\n"
    out += "    public static let allCases: [SFSymbolRelease] = [\n"
    out += sortedReleases.map { "        .\($0.swiftName)," }.joined(separator: "\n")
    out += "\n    ]\n}\n\n"
    out += """
    public extension SFSymbol {
        /// The SF Symbols app version this catalog was generated from.
        static let sfSymbolsVersion = "\(appVersion)"

        /// The newest SF Symbols metadata release in this catalog.
        static let metadataVersion = "\(sortedReleases.last!.id)"
    }

    """
    write(out, to: "Generated/SFSymbolRelease+All.swift")
}

// Categories
do {
    var out = header + "/// The categories the SF Symbols app sorts symbols into.\n"
    out += "public enum SFSymbolCategory: String, CaseIterable, Hashable, Sendable {\n"
    for category in categories {
        out += "    /// \(category.label)\n    case \(category.swiftName)\(category.swiftName == category.key ? "" : " = \"\(category.key)\"")\n"
    }
    out += "\n    /// The name the SF Symbols app shows for this category.\n    public var label: String {\n        switch self {\n"
    for category in categories { out += "        case .\(category.swiftName.replacingOccurrences(of: "`", with: "")): \"\(category.label)\"\n" }
    out += "        }\n    }\n\n    /// The symbol the SF Symbols app uses as this category's icon.\n    public var iconName: String {\n        switch self {\n"
    for category in categories { out += "        case .\(category.swiftName.replacingOccurrences(of: "`", with: "")): \"\(category.icon)\"\n" }
    out += "        }\n    }\n}\n"
    write(out, to: "Generated/SFSymbolCategory.swift")
}

// Family list
do {
    var out = header + "public extension SFSymbol {\n"
    out += "    /// Every symbol family: the first component of a symbol name, such as `airplane` in `airplane.departure`.\n"
    out += "    enum Family: String, CaseIterable, Hashable, Sendable {\n"
    for family in familyKeys {
        let accessor = identifier(accessorName(ofFamily: family))
        out += "        case \(accessor)\(accessorName(ofFamily: family) == family ? "" : " = \"\(family)\"")\n"
    }
    out += "    }\n}\n"
    write(out, to: "Generated/SFSymbol+Family.swift")
}

// Families
for family in familyKeys {
    let names = families[family]!
    let type = typeName(ofFamily: family)
    let accessor = identifier(accessorName(ofFamily: family))
    let hasPlainSymbol = names.contains(family)
    let folder = family.first!.isNumber ? "0-9" : String(family.first!).uppercased()
    var out = header + "public extension SFSymbol {\n"

    if hasPlainSymbol {
        out += docComment(for: family, indent: "    ") + "\n"
        out += "    ///\n    /// Its \(names.count) family members are listed in ``SFSymbol/\(type)``.\n"
        out += "    static let \(accessor) = SFSymbolFamilyRoot<\(type)>()\n\n"
    } else {
        out += "    /// The `\(family)` symbol family (\(names.count) symbols). `\(family)` itself is not a symbol.\n"
        out += "    static let \(accessor) = SFSymbolFamilyNamespace<\(type)>()\n\n"
    }

    out += "    /// The `\(family)` symbol family.\n"
    out += "    struct \(type): SFSymbolFamily {\n"
    out += "        public static let name = \"\(family)\"\n"
    out += "        public let rawValue: String\n\n"
    out += "        public init?(rawValue: String) {\n            guard Self.isMember(rawValue) else { return nil }\n            self.rawValue = rawValue\n        }\n\n"
    out += "        init(unchecked rawValue: String) {\n            self.rawValue = rawValue\n        }\n"

    for name in names where name != family {
        out += "\n" + docComment(for: name, indent: "        ") + "\n"
        for attribute in availabilityAttributes(for: name, indent: "        ") { out += attribute + "\n" }
        out += "        public static let \(identifier(memberName(of: name, family: family))) = Self(unchecked: \"\(name)\")\n"
    }

    out += "\n        /// Every symbol in the `\(family)` family, including renamed ones.\n"
    out += "        public static let allCases: [Self] = [\n"
    out += names.map { "            \"\($0)\"," }.joined(separator: "\n")
    out += "\n        ].map(Self.init(unchecked:))\n"
    out += "    }\n}\n"
    write(out, to: "Generated/Families/\(folder)/SFSymbol+\(type).swift")
}

// Catalog
do {
    var entries: [String] = []
    for name in allNames {
        var entry: [String: Any] = ["name": name, "introduced": introducedByName[name]!]
        if let value = symbolCategories[name], !value.isEmpty { entry["categories"] = value.sorted() }
        if let value = searchKeywords[name], !value.isEmpty { entry["keywords"] = value }
        if let value = layersets[name], !value.isEmpty { entry["renderingModes"] = value }
        if symbolCategories[name]?.contains("variable") == true { entry["variableValue"] = true }
        if let value = baseSymbol[name] { entry["baseSymbol"] = value }
        if let value = previousNames[name], !value.isEmpty { entry["previousNames"] = value.sorted() }
        if let value = renames[name] { entry["renamedTo"] = value }
        if let value = localizedVariants[name] { entry["localizedVariants"] = value.sorted() }
        if localizedSet.contains(name) { entry["localizationOf"] = localizationBase(name) }
        let data = try! JSONSerialization.data(withJSONObject: entry, options: [.sortedKeys, .withoutEscapingSlashes])
        entries.append(String(decoding: data, as: UTF8.self))
    }
    let json = "{\"metadataVersion\":\"\(sortedReleases.last!.id)\",\"symbols\":[\n" + entries.joined(separator: ",\n") + "\n]}\n"
    write(json, to: "Resources/symbols.json")
}

print("""
Generated from \(metadataDirectory.path) (SF Symbols \(appVersion), metadata \(sortedReleases.last!.id)):
  \(allNames.count) symbols (\(memberNames.count) family members, \(localizedNames.count) localized variants)
  \(familyKeys.count) families, \(renames.count) renamed symbols, \(sortedReleases.count) releases, \(categories.count) categories
""")

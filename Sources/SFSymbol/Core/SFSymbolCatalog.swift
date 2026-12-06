//
//  SFSymbolCatalog.swift
//  SFSymbol
//
//  SFSymbol is released under the MIT license. See LICENSE for details.
//

import Foundation

/// Loads `symbols.json` once, on first use, and answers lookups and filters.
final class SFSymbolCatalog: Sendable {
    static let shared = SFSymbolCatalog()

    /// Every symbol, sorted by name.
    let all: [SFSymbol]
    /// Every symbol except localized variants: the candidates for filtering.
    let selectable: [SFSymbol]
    /// The selectable symbols of each family, keyed by family name.
    let membersByFamily: [String: [SFSymbol]]
    private let metadataByName: [String: SFSymbolMetadata]

    private struct File: Decodable {
        let symbols: [Entry]
    }

    private struct Entry: Decodable {
        let name: String
        let introduced: String
        let categories: [String]?
        let keywords: [String]?
        let renderingModes: [String: String]?
        let variableValue: Bool?
        let baseSymbol: String?
        let previousNames: [String]?
        let renamedTo: String?
        let localizedVariants: [String]?
        let localizationOf: String?
    }

    private init() {
        guard let url = Bundle.module.url(forResource: "symbols", withExtension: "json") else {
            fatalError("SFSymbol: symbols.json is missing from the package resources.")
        }
        let file: File
        do {
            file = try JSONDecoder().decode(File.self, from: Data(contentsOf: url))
        } catch {
            fatalError("SFSymbol: could not read symbols.json: \(error)")
        }

        let releases = Dictionary(uniqueKeysWithValues: SFSymbolRelease.allCases.map { ($0.id, $0) })
        func release(_ id: String) -> SFSymbolRelease {
            guard let release = releases[id] else { fatalError("SFSymbol: unknown release \(id) in symbols.json") }
            return release
        }

        var metadataByName: [String: SFSymbolMetadata] = [:]
        metadataByName.reserveCapacity(file.symbols.count)
        for entry in file.symbols {
            var modes: [SFSymbolRenderingMode: SFSymbolRelease] = [:]
            for (key, id) in entry.renderingModes ?? [:] {
                if let mode = SFSymbolRenderingMode(rawValue: key) { modes[mode] = release(id) }
            }
            metadataByName[entry.name] = SFSymbolMetadata(
                name: entry.name,
                introduced: release(entry.introduced),
                categories: Set((entry.categories ?? []).compactMap(SFSymbolCategory.init(rawValue:))),
                keywords: entry.keywords ?? [],
                renderingModes: modes,
                supportsVariableValue: entry.variableValue ?? false,
                baseSymbol: entry.baseSymbol,
                previousNames: entry.previousNames ?? [],
                renamedTo: entry.renamedTo,
                localizedVariants: entry.localizedVariants ?? [],
                localizationOf: entry.localizationOf
            )
        }
        self.metadataByName = metadataByName
        all = file.symbols.map { SFSymbol(unchecked: $0.name) }
        selectable = file.symbols.filter { $0.localizationOf == nil }.map { SFSymbol(unchecked: $0.name) }
        membersByFamily = Dictionary(grouping: selectable) { metadataByName[$0.rawValue]!.family }
    }

    func contains(_ name: String) -> Bool {
        metadataByName[name] != nil
    }

    func metadata(for name: String) -> SFSymbolMetadata {
        guard let metadata = metadataByName[name] else {
            fatalError("SFSymbol: \(name) is not in symbols.json")
        }
        return metadata
    }

    /// Whether `name` can be shown on every OS in `systems`.
    func isAvailable(_ name: String, in systems: [SFSymbolOSVersion]) -> Bool {
        guard let metadata = metadataByName[name] else { return false }
        return systems.allSatisfy(metadata.introduced.isAvailable(in:))
    }

    /// The symbols from `candidates` that can be shown on every OS in `systems`.
    ///
    /// A renamed symbol is left out when its new name also works on those systems,
    /// so each symbol appears once, under the best name.
    func filter<S: SymbolImage>(_ candidates: [S], availableIn systems: [SFSymbolOSVersion]) -> [S] {
        candidates.filter { candidate in
            guard let metadata = metadataByName[candidate.rawValue],
                  metadata.localizationOf == nil,
                  systems.allSatisfy(metadata.introduced.isAvailable(in:))
            else { return false }
            if let newName = metadata.renamedTo, isAvailable(newName, in: systems) { return false }
            return true
        }
    }
}

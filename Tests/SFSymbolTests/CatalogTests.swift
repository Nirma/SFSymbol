//
//  CatalogTests.swift
//  SFSymbol
//
//  SFSymbol is released under the MIT license. See LICENSE for details.
//

import Foundation
import Testing
@testable import SFSymbol

@Suite("Catalog")
struct CatalogTests {
    @Test func allCasesContainsEverySymbolOnceInOrder() {
        let names = SFSymbol.allCases.map(\.rawValue)
        #expect(names.count > 9_000)
        #expect(Set(names).count == names.count)
        #expect(names == names.sorted())
    }

    @Test func everyFamilyMemberBelongsToExactlyOneFamily() {
        let members = SFSymbol.Family.allCases.flatMap(\.allSymbols)
        let selectable = SFSymbol.allCases.filter { !$0.metadata.isLocalizedVariant }
        #expect(members.count == selectable.count)
        #expect(Set(members) == Set(selectable))
    }

    @Test func generatedFamilyMatchesCatalog() {
        #expect(SFSymbol.Airplane.allCases.map(\.symbol) == SFSymbol.Family.airplane.allSymbols)
    }

    @Test func lookupByName() {
        #expect(SFSymbol(rawValue: "airplane.departure") == SFSymbol.airplane.departure.symbol)
        #expect(SFSymbol(rawValue: "not.a.real.symbol") == nil)
        #expect(SFSymbol.Airplane(rawValue: "airplane.departure") == SFSymbol.airplane.departure)
        #expect(SFSymbol.Airplane(rawValue: "car") == nil)
    }

    @Test func codableRoundTrip() throws {
        let symbols = [SFSymbol.airplane.symbol, SFSymbol.airplane.departure.symbol]
        let data = try JSONEncoder().encode(symbols)
        #expect(String(decoding: data, as: UTF8.self) == #"["airplane","airplane.departure"]"#)
        #expect(try JSONDecoder().decode([SFSymbol].self, from: data) == symbols)
        #expect(throws: DecodingError.self) { try JSONDecoder().decode(SFSymbol.self, from: Data(#""nope""#.utf8)) }
    }

    @Test func releasesAreOrdered() {
        #expect(SFSymbolRelease.allCases == SFSymbolRelease.allCases.sorted())
        #expect(SFSymbolRelease(id: "2024") == .release2024)
        #expect(SFSymbolRelease.release2024.minimumVersion(for: .iOS) == SFSymbolVersion(18))
        #expect(SFSymbolRelease.release2024.minimumVersion(for: .visionOS) == SFSymbolVersion(2))
    }
}

@Suite("Families")
struct FamilyTests {
    @Test func rootIsThePlainSymbol() {
        #expect(SFSymbol.airplane.rawValue == "airplane")
        #expect(SFSymbol.airplane.symbol == SFSymbol(rawValue: "airplane"))
        #expect(SFSymbol.airplane.circle.rawValue == "airplane.circle")
        #expect(SFSymbol.airplane.circleFill.rawValue == "airplane.circle.fill")
    }

    @Test func rootListsWholeFamily() {
        let names = SFSymbol.airplane.allCases.map(\.rawValue)
        #expect(names.contains("airplane"))
        #expect(names.contains("airplane.departure"))
        #expect(names.allSatisfy { $0 == "airplane" || $0.hasPrefix("airplane.") })
        #expect(SFSymbol.airplane.allCases == SFSymbol.Airplane.allCases)
    }

    @Test func familiesWithoutPlainSymbol() {
        #expect(SFSymbol(rawValue: "rb") == nil)
        #expect(SFSymbol.rb.name == "rb")
        #expect(!SFSymbol.rb.allCases.isEmpty)
    }

    @Test func keywordFamilies() {
        #expect(SFSymbol.return.rawValue == "return")
        #expect(SFSymbol.case.rawValue == "case")
        #expect(SFSymbol.Family.return.name == "return")
    }

    @Test func familyFiltering() {
        let iOS15 = SFSymbol.airplane.allSymbols(availableIn: .iOS(15)).map(\.rawValue)
        #expect(iOS15.contains("airplane.departure"))
        #expect(!iOS15.contains("airplane.cloud"))
    }
}

@Suite("Availability")
struct AvailabilityTests {
    @Test func minimumVersions() {
        let departure = SFSymbol.airplane.departure
        #expect(departure.minimumVersion(for: .iOS) == SFSymbolVersion(15))
        #expect(departure.minimumVersion(for: .macOS) == SFSymbolVersion(12))
        #expect(departure.introduced == .release2021)
        #expect(departure.isAvailable(in: .iOS(15)))
        #expect(!departure.isAvailable(in: .iOS(14, 5)))
        #expect(departure.isAvailable(in: .iOS(17), .macOS(14)))
        #expect(!departure.isAvailable(in: .iOS(17), .macOS(11)))
    }

    @Test func allSymbolsAvailableIn() {
        let iOS17 = SFSymbol.allSymbols(availableIn: .iOS(17))
        #expect(iOS17.contains(SFSymbol.airplane.departure.symbol))
        #expect(!iOS17.contains(SFSymbol(rawValue: "airplane.cloud")!))
        #expect(iOS17.allSatisfy { $0.minimumVersion(for: .iOS) <= SFSymbolVersion(17) })
        #expect(iOS17.allSatisfy { !$0.metadata.isLocalizedVariant })

        let iOS27 = SFSymbol.allSymbols(availableIn: .iOS(27, 9))
        #expect(iOS17.count < iOS27.count)

        let both = SFSymbol.allSymbols(availableIn: .iOS(17), .macOS(13))
        #expect(both.allSatisfy { $0.isAvailable(in: .iOS(17), .macOS(13)) })
    }

    @Test func renamedSymbolsAppearOnceUnderTheBestName() throws {
        let old = try #require(SFSymbol.allCases.first { symbol in
            guard let new = symbol.renamedTo else { return false }
            return new.minimumVersion(for: .iOS) > symbol.minimumVersion(for: .iOS)
        })
        let new = try #require(old.renamedTo)
        let oldVersion = old.minimumVersion(for: .iOS), newVersion = new.minimumVersion(for: .iOS)
        let before = SFSymbol.allSymbols(availableIn: .iOS(oldVersion.major, oldVersion.minor))
        #expect(before.contains(old))
        #expect(!before.contains(new))
        let after = SFSymbol.allSymbols(availableIn: .iOS(newVersion.major, newVersion.minor))
        #expect(after.contains(new))
        #expect(!after.contains(old))
    }

    @Test func introducedIn() {
        let iOS18 = SFSymbol.allSymbols(introducedIn: .iOS(18))
        #expect(!iOS18.isEmpty)
        #expect(iOS18.allSatisfy { $0.minimumVersion(for: .iOS) == SFSymbolVersion(18) })
        #expect(SFSymbol.allSymbols(introducedIn: .release2024).allSatisfy { $0.introduced == .release2024 })
    }

    @Test func categoriesAndSearch() {
        #expect(SFSymbol.allSymbols(in: .transportation).contains(SFSymbol.airplane.symbol))
        #expect(SFSymbol.search("AIRPLANE").contains(SFSymbol.airplane.departure.symbol))
        #expect(SFSymbol.search("   ").isEmpty)
    }

    @Test func metadata() {
        let circle = SFSymbol.airplane.circle.metadata
        #expect(circle.family == "airplane")
        #expect(circle.categories.contains(.transportation))
        #expect(circle.supportsVariableValue)
        #expect(circle.renderingModes[.multicolor] == .release2023)
    }
}

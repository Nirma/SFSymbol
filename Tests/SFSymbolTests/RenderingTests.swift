//
//  RenderingTests.swift
//  SFSymbol
//
//  SFSymbol is released under the MIT license. See LICENSE for details.
//

import SwiftUI
import Testing
@testable import SFSymbol

#if canImport(AppKit) && !targetEnvironment(macCatalyst)
import AppKit
private func systemImage(_ symbol: some SymbolImage) -> NSImage? { NSImage(symbol: symbol) }
#elseif canImport(UIKit)
import UIKit
private func systemImage(_ symbol: some SymbolImage) -> UIImage? { UIImage(symbol: symbol) }
#endif

@Suite("Rendering")
struct RenderingTests {
    /// The catalog's availability data must match the running OS: every symbol it calls available has to render.
    @Test func everyAvailableSymbolRendersOnThisOS() {
        let missing = SFSymbol.availableSymbols.filter { systemImage($0) == nil }.map(\.rawValue)
        #expect(missing.isEmpty, "Not rendered on \(SFSymbolOSVersion.current): \(missing.prefix(20))")
    }

    @Test func familyMembersRender() {
        #expect(systemImage(SFSymbol.airplane) != nil)
        #expect(systemImage(SFSymbol.airplane.departure) != nil)
    }

    @Test func swiftUIImage() {
        #expect(Image(symbol: SFSymbol.airplane.departure) == Image(systemName: "airplane.departure"))
        #expect(SFSymbol.airplane.image == Image(systemName: "airplane"))
    }
}

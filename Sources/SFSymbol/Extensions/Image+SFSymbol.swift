//
//  Image+SFSymbol.swift
//  SFSymbol
//
//  SFSymbol is released under the MIT license. See LICENSE for details.
//

import SwiftUI

public extension Image {
    /// Creates an image of an SF Symbol, such as `Image(symbol: SFSymbol.airplane.departure)`.
    init(symbol: some SymbolImage) {
        self.init(systemName: symbol.rawValue)
    }

    /// Creates an image of an SF Symbol with a variable value between 0 and 1.
    @available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
    init(symbol: some SymbolImage, variableValue: Double?) {
        self.init(systemName: symbol.rawValue, variableValue: variableValue)
    }
}

@available(watchOS 7.0, *)
public extension Label where Title == Text, Icon == Image {
    /// Creates a label with a title and an SF Symbol, such as `Label("Departures", symbol: SFSymbol.airplane.departure)`.
    init(_ title: some StringProtocol, symbol: some SymbolImage) {
        self.init(title, systemImage: symbol.rawValue)
    }
}

//
//  SymbolImage.swift
//  SFSymbol
//
//  SFSymbol is released under the MIT license. See LICENSE for details.
//

import SwiftUI

/// A value whose raw value is an SF Symbols name, such as `"airplane.departure"`.
///
/// `SFSymbol`, every family member such as `SFSymbol.Airplane`, and every family root such as
/// `SFSymbol.airplane` conform to this protocol, so all of them can be turned into images.
public protocol SymbolImage: RawRepresentable where RawValue == String {}

public extension SymbolImage {
    /// A SwiftUI image of this symbol.
    var image: Image {
        Image(systemName: rawValue)
    }

    /// A SwiftUI image of this symbol with a variable value between 0 and 1.
    @available(iOS 16.0, macOS 13.0, tvOS 16.0, watchOS 9.0, *)
    func image(variableValue: Double?) -> Image {
        Image(systemName: rawValue, variableValue: variableValue)
    }
}

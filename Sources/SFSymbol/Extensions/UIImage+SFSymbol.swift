//
//  UIImage+SFSymbol.swift
//  SFSymbol
//
//  SFSymbol is released under the MIT license. See LICENSE for details.
//

#if canImport(UIKit)
import UIKit

public extension UIImage {
    /// Creates an image of an SF Symbol, such as `UIImage(symbol: SFSymbol.airplane.departure)`.
    convenience init?(symbol: some SymbolImage) {
        self.init(systemName: symbol.rawValue)
    }

    /// Creates an image of an SF Symbol with a symbol configuration.
    convenience init?(symbol: some SymbolImage, configuration: UIImage.Configuration?) {
        self.init(systemName: symbol.rawValue, withConfiguration: configuration)
    }
}
#endif

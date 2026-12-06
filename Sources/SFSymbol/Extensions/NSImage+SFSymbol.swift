//
//  NSImage+SFSymbol.swift
//  SFSymbol
//
//  SFSymbol is released under the MIT license. See LICENSE for details.
//

#if canImport(AppKit) && !targetEnvironment(macCatalyst)
import AppKit

public extension NSImage {
    /// Creates an image of an SF Symbol, such as `NSImage(symbol: SFSymbol.airplane.departure)`.
    convenience init?(symbol: some SymbolImage, accessibilityDescription description: String? = nil) {
        self.init(systemSymbolName: symbol.rawValue, accessibilityDescription: description)
    }
}
#endif

# SFSymbol

![Build Status](https://github.com/nirma/sfsymbol/actions/workflows/build.yml/badge.svg)
[![Swift Package Manager compatible](https://img.shields.io/badge/Swift%20Package%20Manager-compatible-purple.svg)](https://github.com/apple/swift-package-manager)
[![License](http://img.shields.io/:license-mit-blue.svg)](http://doge.mit-license.org)

Every SF Symbol as a type-safe Swift value, with the OS versions it needs and all the metadata from the SF Symbols app.

```swift
SFSymbol.airplane.departure.image                    // a SwiftUI Image, checked at compile time
SFSymbol.allSymbols(availableIn: .iOS(17))           // every symbol an iOS 17 app can show
```

- **All 9,700+ symbols** through SF Symbols 27.3, grouped into families: `SFSymbol.airplane`, `SFSymbol.airplane.departure`, …
- **Compile-time availability.** Every symbol carries `@available`, so using a symbol your deployment target can't show is a compiler error.
- **Filter by OS.** List exactly the symbols available on a platform and version, or the ones that are new in it.
- **`CaseIterable` everywhere.** Iterate the whole catalog, a family, the releases, or the categories.
- **Metadata.** Categories, search keywords, rendering-mode availability, variable-value support, renames, and localized variants.

## Requirements

- Swift 6.1 or later (Xcode 16.3 or later)
- iOS 15, macOS 11, tvOS 15, watchOS 6, visionOS 1 or later

## Installation

SFSymbol is distributed with the Swift Package Manager.

In Xcode, choose **File › Add Package Dependencies…** and enter:

```
https://github.com/Nirma/SFSymbol
```

Or add it to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/Nirma/SFSymbol", from: "4.0.0"),
],
targets: [
    .target(name: "MyApp", dependencies: ["SFSymbol"]),
]
```

## Usage

### Symbols and families

Symbols are grouped by the first part of their name. Each family has an entry point on `SFSymbol`, and the family's other symbols are properties of it:

| SF Symbols name | Swift |
|---|---|
| `airplane` | `SFSymbol.airplane` |
| `airplane.departure` | `SFSymbol.airplane.departure` |
| `airplane.circle.fill` | `SFSymbol.airplane.circleFill` |
| `person.3.sequence.fill` | `SFSymbol.person._3SequenceFill` |
| `0.circle` | `SFSymbol.number0.circle` |
| `return` | `SFSymbol.return` |

The entry point is itself the plain symbol when one exists, so `SFSymbol.airplane` is the `airplane` symbol. Some families have no plain symbol (for example, only `aqi.low`, `aqi.medium`, … exist); their entry point lists the members but isn't an image.

### SwiftUI

```swift
import SFSymbol
import SwiftUI

struct FlightRow: View {
    var body: some View {
        HStack {
            SFSymbol.airplane.departure.image
            Image(symbol: SFSymbol.airplane.arrival)
            Label("Departures", symbol: SFSymbol.airplane.departure)
        }
    }
}
```

Variable values (iOS 16, macOS 13 and later):

```swift
SFSymbol.wifi.image(variableValue: 0.5)
Image(symbol: SFSymbol.speaker.wave3, variableValue: volume)
```

### UIKit and AppKit

```swift
let image = UIImage(symbol: SFSymbol.airplane.departure)
let large = UIImage(symbol: SFSymbol.airplane.departure,
                    configuration: UIImage.SymbolConfiguration(pointSize: 32))

let macImage = NSImage(symbol: SFSymbol.airplane.departure, accessibilityDescription: "Departure")
```

### Compile-time availability

Each symbol is annotated with the OS versions that include it. If your app targets iOS 16, a symbol that needs iOS 18 doesn't compile without a check:

```swift
SFSymbol.airplane.cloud.image
// error: 'cloud' is only available in iOS 26.0 or newer

if #available(iOS 26, *) {
    SFSymbol.airplane.cloud.image   // OK
}
```

Autocomplete and Quick Help show each symbol's name and minimum versions:

```swift
/// `airplane.departure` — iOS 15.0 · macOS 12.0 · tvOS 15.0 · watchOS 8.0 · visionOS 1.0
```

### Every symbol: `allCases`

`SFSymbol` is `CaseIterable`. `allCases` contains every symbol in the catalog, whatever OS it needs:

```swift
SFSymbol.allCases.count                       // 9,723
SFSymbol.allCases.map(\.rawValue)             // ["0.circle", "0.circle.ar", "0.circle.fill", …]
```

Each family is `CaseIterable` too:

```swift
SFSymbol.airplane.allCases                    // airplane, airplane.arrival, airplane.circle, …
SFSymbol.Airplane.allCases                    // the same list
SFSymbol.Family.allCases                      // all 897 families
SFSymbol.Family.airplane.allSymbols           // a family's symbols as [SFSymbol]
```

`SFSymbolRelease`, `SFSymbolCategory`, `SFSymbolPlatform` and `SFSymbolRenderingMode` are `CaseIterable` as well.

### Filtering by OS: `allSymbols(availableIn:)`

List the symbols a given OS can show:

```swift
SFSymbol.allSymbols(availableIn: .iOS(17))
SFSymbol.allSymbols(availableIn: .macOS(14, 2))
SFSymbol.allSymbols(availableIn: .iOS(17), .macOS(14), .watchOS(10))   // must work on all of them
SFSymbol.availableSymbols                                              // the OS the code is running on
```

The same works within a family:

```swift
SFSymbol.airplane.allSymbols(availableIn: .iOS(15))
SFSymbol.airplane.availableSymbols
```

`allSymbols(availableIn:)` is built for showing symbols to people, for example in a symbol picker:

- Localized variants such as `character.book.closed.ja` are left out, because the system picks them automatically from the base name.
- Each renamed symbol appears once: under its new name if that name works on the OS you asked for, otherwise under its old name.

A symbol picker limited to your deployment target:

```swift
struct SymbolPicker: View {
    @Binding var selection: SFSymbol?
    let symbols = SFSymbol.allSymbols(availableIn: .iOS(17))

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 44))]) {
                ForEach(symbols) { symbol in
                    Button { selection = symbol } label: { symbol.image }
                }
            }
        }
    }
}
```

### What's new

```swift
SFSymbol.allSymbols(introducedIn: .iOS(18))           // first available in iOS 18.0
SFSymbol.allSymbols(introducedIn: .release2025)       // added in the 2025 SF Symbols release

for release in SFSymbolRelease.allCases {
    print(release.id, release.iOS, SFSymbol.allSymbols(introducedIn: release).count)
}
```

### Checking a single symbol

```swift
let symbol = SFSymbol.airplane.departure

symbol.minimumVersion(for: .iOS)             // 15.0
symbol.isAvailable(in: .iOS(15))             // true
symbol.isAvailable(in: .iOS(17), .macOS(11)) // false: needs macOS 12
symbol.isAvailableOnCurrentOS                // checked against the running OS
symbol.introduced                            // .release2021 (minimums for every platform)
```

### Symbols from strings

Look up a symbol you received at runtime, for example from a server, and check that it can be shown:

```swift
if let symbol = SFSymbol(rawValue: name), symbol.isAvailableOnCurrentOS {
    symbol.image
}
```

`SFSymbol` is `Codable` as its name, and decoding fails for names that aren't SF Symbols:

```swift
struct Shortcut: Codable {
    var title: String
    var symbol: SFSymbol      // encoded as "airplane.departure"
}
```

### Metadata

```swift
let metadata = SFSymbol.airplane.circle.metadata

metadata.categories              // [.multicolor, .transportation, .variable]
metadata.keywords                // extra search terms from the SF Symbols app
metadata.renderingModes          // [.hierarchical: .release2021, .multicolor: .release2023]
metadata.supportsVariableValue   // true
metadata.baseSymbol              // "airplane"
metadata.previousNames           // names it had in earlier releases
metadata.renamedTo               // the new name, if Apple renamed it
metadata.localizedVariants       // script variants, such as ["ar", "hi"]
```

Categories and search:

```swift
SFSymbol.allSymbols(in: .transportation)
SFSymbol.search("plane")                      // matches names and keywords

for category in SFSymbolCategory.allCases {
    print(category.label, category.iconName)  // "Transportation", "car.fill"
}
```

### Renamed symbols

When Apple renames a symbol, the old name keeps working on every OS. SFSymbol marks the old name as deprecated only from the OS version where the new name exists, so you get a warning only once you can act on it:

```swift
// Deployment target macOS 13: no warning, because the new name needs macOS 26.
SFSymbol.cursorarrow.andSquareOnSquareDashed

// Deployment target macOS 26:
// warning: 'andSquareOnSquareDashed' was deprecated in macOS 26.0:
//          Renamed to "pointer.arrow.and.square.on.square.dashed" (SFSymbol.pointer.arrowAndSquareOnSquareDashed)
```

### Mixing families

Family members have their own types (`SFSymbol.Airplane`, `SFSymbol.Car`, …). Use `.symbol` to get a plain `SFSymbol` for collections that mix families:

```swift
let tabs: [SFSymbol] = [SFSymbol.house.symbol, SFSymbol.airplane.departure.symbol, SFSymbol.gear.symbol]
```

Everything that accepts a symbol (`Image(symbol:)`, `UIImage(symbol:)`, `Label(_:symbol:)`, …) takes any of these types directly.

## Project structure

```mermaid
graph LR
    root["SFSymbol/"] --> pkg["Package.swift"]
    root --> readme["README.md"]
    root --> scripts["Scripts/"]
    root --> sources["Sources/SFSymbol/"]
    root --> tests["Tests/SFSymbolTests/"]
    root --> ci[".github/workflows/build.yml"]

    scripts --> gen["generate-symbols.swift<br/><i>regenerates Generated/ and symbols.json</i>"]

    sources --> core["Core/<br/><i>hand-written</i>"]
    sources --> generated["Generated/<br/><i>do not edit</i>"]
    sources --> resources["Resources/"]
    sources --> ext["Extensions/"]

    core --> coreFiles["SFSymbol.swift<br/>SFSymbolFamily.swift<br/>SFSymbolCatalog.swift<br/>SFSymbolMetadata.swift<br/>SFSymbolRelease.swift<br/>SymbolImage.swift"]

    generated --> genFiles["SFSymbol+Family.swift<br/>SFSymbolCategory.swift<br/>SFSymbolRelease+All.swift"]
    generated --> families["Families/"]
    families --> f09["0-9/<br/>SFSymbol+Number0.swift …"]
    families --> fA["A/<br/>SFSymbol+Airplane.swift …"]
    families --> fMore["B/ … Z/<br/><i>one file per family, 897 in total</i>"]

    resources --> json["symbols.json<br/><i>metadata for every symbol</i>"]

    ext --> extFiles["Image+SFSymbol.swift<br/>UIImage+SFSymbol.swift<br/>NSImage+SFSymbol.swift"]

    tests --> testFiles["CatalogTests.swift<br/>RenderingTests.swift"]

    gen -. writes .-> generated
    gen -. writes .-> json
```

## Updating to a new SF Symbols release

The symbol files and the metadata catalog are generated from the SF Symbols app. To update:

1. Install the latest [SF Symbols app](https://developer.apple.com/sf-symbols/) (the beta works too).
2. From the repository root, run:

   ```shell
   swift Scripts/generate-symbols.swift
   ```

3. Run `swift test`.

The script reads the metadata from `SF Symbols Beta.app`, or `SF Symbols.app` if the beta isn't installed. Pass `--metadata <folder>` to use a different copy. It rewrites `Sources/SFSymbol/Generated/` (one file per family, in a folder per letter) and `Sources/SFSymbol/Resources/symbols.json`. Don't edit those by hand.

## Migrating from SFSymbol 3

Version 4 replaces the per-version enums (`SFSymbol6`, `SFSymbol5`, … `SFSymbol`) with a single catalog:

| SFSymbol 3 | SFSymbol 4 |
|---|---|
| `SFSymbol6.Camera.cameraMeteringPartial` | `SFSymbol.camera.meteringPartial` |
| `SFSymbol6.Abs.absBrakesignal` | `SFSymbol.abs.brakesignal` |
| `SFSymbol5.abc` | `SFSymbol.abc` |
| Choosing `SFSymbol4` to stay compatible with iOS 16 | Any symbol; the compiler checks availability against your deployment target |
| `symbol.image` (`Image?`) | `symbol.image` (`Image`) |

CocoaPods and Carthage are no longer supported. Use the Swift Package Manager.

## Contributing

Contributions are welcome. Open an issue or send a pull request. If you change generated code, change `Scripts/generate-symbols.swift` and regenerate instead of editing the output.

## License

SFSymbol is released under the MIT license. [See LICENSE](https://github.com/Nirma/SFSymbol/blob/master/LICENSE) for details.

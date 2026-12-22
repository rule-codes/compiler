# compiler

The Swift compiler run as a program, for tests that expect a source to compile or to be rejected with a named diagnostic.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/compiler", branch: "main")`
- `.product(name: "Compiler", package: "compiler")`
- `.product(name: "Compiler Test Support", package: "compiler")`

## Products

- `Compiler` (library)
- `Compiler Test Support` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Compiler

- `Compiler` (enum)

### Compiler_Test_Support

- `Compiler.Error` (enum)
- `Compiler.Laws` (enum)
- `Compiler.Products` (struct)
- `Compiler.Run` (struct)

## Laws

- `Compiler.Laws.outcome(_:)`
- `Compiler.Laws.resolution(_:)`
- `Compiler.Laws.termination(_:above:)`

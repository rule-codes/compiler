# compiler

The Swift compiler run as a program, for tests that expect a source to compile or to be rejected with a named diagnostic.

Class: atom.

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
- `Compiler.Products` (struct)
- `Compiler.Run` (struct)

## Laws

- `Compiler.Laws.outcome(_:)`
- `Compiler.Laws.resolution(_:)`
- `Compiler.Laws.termination(_:above:)`

# compiler

Use this package when a test needs the Swift compiler itself: to check that a source compiles, or that the compiler rejects it with a named diagnostic. Add `Compiler Test Support` to a test target. Start from `Compiler.run(_:timeout:)`, which runs `swiftc` with the arguments you give and returns a `Compiler.Run`. When the source imports the package under test, use `Compiler.Products(holding:above:)` to find that package's build products, and pass its `search` and `plugins(_:)` arguments to the run.

## Laws

- `Compiler.run(_:timeout:)` runs `swiftc` through `xcrun` on macOS, through `env` on Linux, and from the `PATH` on Windows. It reads standard output and standard error together.
- A run that lasts longer than its time limit is terminated, and is reported as `Compiler.Error.timeout` with what it wrote until then.
- `succeeded` and `rejected` hold only for a run that exited: a run that a signal ended, such as a compiler crash, is `signalled` and is neither.
- `resolved` is false when the compiler could not find or load an imported module, so a rejection is about the source itself only when the run is also `resolved`.
- `Compiler.Products(holding:above:)` searches from the bundle upward, and stops at the root of the file system with `Compiler.Error.missing`.
- The `Compiler` target holds only the namespace `Compiler`; everything that runs the Swift compiler for tests is in `Compiler Test Support`.
- The package depends on no other package. Any package's tests can depend on it without forming a loop in the package graph.

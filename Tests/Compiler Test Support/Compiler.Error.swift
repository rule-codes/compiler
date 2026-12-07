extension Compiler {
    /// Why the Swift compiler could not be run, or the build products it needs not found.
    public enum Error: Swift.Error, Sendable, Equatable {
        /// The compiler could not be started.
        case launch(String)

        /// The compiler ran longer than its time limit; the output it wrote until then.
        case timeout(String)

        /// No directory above the start holds the named module or plugin.
        case missing(String)
    }
}

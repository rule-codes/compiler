extension Compiler {
    @frozen
    public enum Error: Swift.Error, Sendable, Equatable {
        case launch(String)
        case timeout(String)
        case missing(String)
        case unreadable(String)
    }
}

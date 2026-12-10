extension Compiler {
    @frozen
    public struct Run: Sendable {
        public let status: Int32

        public let signalled: Bool

        public let output: String

        public init(status: Int32, signalled: Bool, output: String) {
            self.status = status
            self.signalled = signalled
            self.output = output
        }
    }
}

extension Compiler.Run {
    public var succeeded: Bool { !signalled && status == 0 }

    public var rejected: Bool { !signalled && status != 0 }

    public var resolved: Bool {
        !Self.unresolved.contains { phrase in
            var rest = output.utf8[...]
            while !rest.isEmpty {
                if rest.starts(with: phrase.utf8) { return true }
                rest = rest.dropFirst()
            }
            return false
        }
    }

    private static let unresolved = [
        "no such module",
        "missing required module",
        "could not build module",
        "compiled module was created by a different version",
    ]
}

extension Compiler {
    /// One run of the Swift compiler: how it ended and what it wrote.
    public struct Run: Sendable {
        /// The exit status, or the number of the signal that ended the run.
        public let status: Int32

        /// Whether a signal ended the run, as when the compiler crashes.
        public let signalled: Bool

        /// What the compiler wrote to standard output and standard error, diagnostics included.
        public let output: String

        public init(status: Int32, signalled: Bool, output: String) {
            self.status = status
            self.signalled = signalled
            self.output = output
        }
    }
}

extension Compiler.Run {
    /// The source compiled: the compiler exited with status zero.
    public var succeeded: Bool { !signalled && status == 0 }

    /// The compiler rejected the source: it exited, with a status other than zero.
    public var rejected: Bool { !signalled && status != 0 }

    /// The compiler found every module the source imports, so a rejection is about the source itself.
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

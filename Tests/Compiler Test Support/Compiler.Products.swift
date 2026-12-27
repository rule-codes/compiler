public import Foundation

extension Compiler {
    @frozen
    public struct Products: Sendable {
        public let directory: URL

        public init(directory: URL) {
            self.directory = directory
        }
    }
}

extension Compiler.Products {
    public init(holding module: String, above bundle: Bundle) throws(Compiler.Error) {
        let name = module.replacingOccurrences(of: " ", with: "_") + ".swiftmodule"
        let files = FileManager.default
        var directory = bundle.bundleURL.standardizedFileURL
        while !files.fileExists(atPath: directory.appendingPathComponent(name).path)
            && !files.fileExists(atPath: directory.appendingPathComponent("Modules").appendingPathComponent(name).path)
        {
            let parent = directory.deletingLastPathComponent().standardizedFileURL
            guard parent.pathComponents.count < directory.pathComponents.count else { throw .missing(name) }
            directory = parent
        }
        self.init(directory: directory)
    }

    public var search: [String] {
        [
            "-I", directory.path,
            "-I", directory.appendingPathComponent("Modules").path,
            "-F", directory.appendingPathComponent("PackageFrameworks").path,
        ]
    }

    public func plugins(_ names: [String]) throws(Compiler.Error) -> [String] {
        #if os(Windows)
            let suffix = ".exe"
        #else
            let suffix = ""
        #endif
        var arguments: [String] = []
        for name in names {
            let candidates = [name, name + "-tool"].map { directory.appendingPathComponent($0 + suffix) }
            guard let executable = candidates.first(where: { FileManager.default.isExecutableFile(atPath: $0.path) })
            else { throw .missing(name) }
            let module = name.replacingOccurrences(of: " ", with: "_")
            arguments += ["-load-plugin-executable", executable.path + "#" + module]
        }
        return arguments
    }
}

public import Foundation

extension Compiler {
    /// The directory a build wrote its modules and macro plugins to, which a source that imports the package under
    /// test is compiled against.
    public struct Products: Sendable {
        /// The directory itself.
        public let directory: URL

        public init(directory: URL) {
            self.directory = directory
        }
    }
}

extension Compiler.Products {
    /// The build products directory of the test bundle `bundle`: the nearest directory above it that holds
    /// `module`'s `.swiftmodule`, directly or in its `Modules` folder.
    ///
    /// `module` is the module's name, with spaces or with underscores (`Eliminator Macro`).
    public init(holding module: String, above bundle: Bundle) throws(Compiler.Error) {
        let name = module.replacingOccurrences(of: " ", with: "_") + ".swiftmodule"
        let files = FileManager.default
        var directory = bundle.bundleURL.standardizedFileURL
        while !files.fileExists(atPath: directory.appendingPathComponent(name).path)
            && !files.fileExists(atPath: directory.appendingPathComponent("Modules").appendingPathComponent(name).path)
        {
            let parent = directory.deletingLastPathComponent().standardizedFileURL
            // At the root the parent is no shorter; on Windows it can be longer (`C:/..`), never the same path.
            guard parent.pathComponents.count < directory.pathComponents.count else { throw .missing(name) }
            directory = parent
        }
        self.init(directory: directory)
    }

    /// The arguments that let the compiler find the modules and frameworks in this directory.
    public var search: [String] {
        [
            "-I", directory.path,
            "-I", directory.appendingPathComponent("Modules").path,
            "-F", directory.appendingPathComponent("PackageFrameworks").path,
        ]
    }

    /// The arguments that load the named macro plugins built into this directory.
    ///
    /// A plugin is named as its target is (`Eliminator Macro Plugin`); its module name is that name with underscores
    /// for spaces.
    public func plugins(_ names: [String]) throws(Compiler.Error) -> [String] {
        var arguments: [String] = []
        for name in names {
            let candidates = [name, name + "-tool"].map { directory.appendingPathComponent($0) }
            guard let executable = candidates.first(where: { FileManager.default.isExecutableFile(atPath: $0.path) })
            else { throw .missing(name) }
            let module = name.replacingOccurrences(of: " ", with: "_")
            arguments += ["-load-plugin-executable", executable.path + "#" + module]
        }
        return arguments
    }
}

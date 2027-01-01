public import Foundation

extension Compiler {
    @frozen
    public struct Products: Sendable {
        public let directory: URL

        public let modules: URL

        public let maps: [String]

        public init(directory: URL, modules: URL? = nil, maps: [String] = []) {
            self.directory = directory
            self.modules = modules ?? directory
            self.maps = maps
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
        let beside = files.fileExists(atPath: directory.appendingPathComponent(name).path)
        let modules = beside ? directory : directory.appendingPathComponent("Modules")
        let recorded = try Self.recorded(in: modules.appendingPathComponent(name))
        self.init(
            directory: directory,
            modules: modules,
            maps: recorded.isEmpty ? try Self.described(for: name, in: directory) : recorded
        )
    }

    public var search: [String] {
        [
            "-I", modules.path,
            "-F", directory.appendingPathComponent("PackageFrameworks").path,
        ] + maps.flatMap { ["-Xcc", Self.flag + $0] }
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

extension Compiler.Products {
    private static let flag = "-fmodule-map-file="

    private static func recorded(in module: URL) throws(Compiler.Error) -> [String] {
        let manager = FileManager.default
        guard manager.fileExists(atPath: module.path) else { return [] }
        let start = Data(flag.utf8)
        let end = Data(".modulemap".utf8)
        var maps: Set<String> = []
        do {
            let files =
                try module.resourceValues(forKeys: [.isDirectoryKey]).isDirectory == true
                ? try manager.contentsOfDirectory(at: module, includingPropertiesForKeys: nil).filter { $0.pathExtension == "swiftmodule" }
                : [module]
            for file in files {
                var rest = try Data(contentsOf: file, options: .mappedIfSafe)[...]
                while let opening = rest.range(of: start), let closing = rest[opening.upperBound...].range(of: end) {
                    maps.insert(String(decoding: rest[opening.upperBound..<closing.upperBound], as: UTF8.self))
                    rest = rest[closing.upperBound...]
                }
            }
        } catch {
            throw .unreadable("\(module.path): \(error)")
        }
        return maps.sorted()
    }

    private static func described(for module: String, in directory: URL) throws(Compiler.Error) -> [String] {
        struct Description: Decodable {
            struct Call: Decodable {
                let moduleOutputPath: String
                let otherArguments: [String]
            }

            let swiftCommands: [String: Call]
        }
        let file = directory.appendingPathComponent("description.json")
        guard FileManager.default.fileExists(atPath: file.path) else { return [] }
        let description: Description
        do {
            description = try JSONDecoder().decode(Description.self, from: Data(contentsOf: file))
        } catch {
            throw .unreadable("\(file.path): \(error)")
        }
        let arguments = description.swiftCommands.values
            .filter { URL(fileURLWithPath: $0.moduleOutputPath).pathComponents.suffix(2) == ["Modules", module] }
            .flatMap(\.otherArguments)
        return Set(arguments.filter { $0.hasPrefix(flag) }.map { String($0.dropFirst(flag.count)) }).sorted()
    }
}

import Compiler_Shimmed
import Compiler_Test_Support
import Foundation
import Standard_Library_Extensions_Test_Support
import Testing

enum `Compiler Tests` {}

private final class Anchor {}

extension `Compiler Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
    }
}

extension `Compiler Tests`.Test.Unit {
    @Test(
        .hang,
        arguments: [
            ("let value: Int = 1\n", nil),
            ("let value: Int = \"one\"\n", "cannot convert value of type 'String' to specified type 'Int'"),
        ] as [(String, String?)]
    )
    func `A source compiles or is rejected with its diagnostic`(source: String, diagnostic: String?) throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("compiler-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent("Source.swift")
        try Data(source.utf8).write(to: file)

        let run = try Compiler.run(["-typecheck", "-module-name", "Source", file.path])

        #expect(run.resolved, "\(run.output)")
        #expect(Compiler.Laws.outcome(run))
        if let diagnostic {
            #expect(run.rejected, "\(run.output)")
            #expect(run.output.contains(diagnostic), "\(run.output)")
        } else {
            #expect(run.succeeded, "\(run.output)")
        }
    }

    @Test(.hang, arguments: [.milliseconds(200), Duration(attoseconds: .min)])
    func `A run that outlasts its time limit is terminated and reported as a timeout`(limit: Duration) throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("compiler-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent("Source.swift")
        let source = (0..<5000).map { index in
            "func f\(index)() -> [Int: String] { [\(index): \"\(index)\"].mapValues { $0 + \"x\" } }\n"
        }
        try Data(source.joined().utf8).write(to: file)

        let error = #expect(throws: Compiler.Error.self) {
            try Compiler.run(
                [
                    "-typecheck", "-module-name", "Source",
                    "-module-cache-path", directory.appendingPathComponent("Modules").path,
                    file.path,
                ],
                timeout: limit
            )
        }
        guard case .timeout = error else {
            Issue.record("Expected a timeout, got \(String(describing: error))")
            return
        }
    }

    @Test(.hang)
    func `A plugin is found under the name the platform gives its executable`() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("compiler-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        #if os(Windows)
            let shell = try #require(ProcessInfo.processInfo.environment.first { $0.key.lowercased() == "comspec" }?.value)
            let file = directory.appendingPathComponent("Some Plugin-tool.exe")
            try FileManager.default.copyItem(atPath: shell, toPath: file.path)
        #else
            let file = directory.appendingPathComponent("Some Plugin-tool")
            #expect(FileManager.default.createFile(atPath: file.path, contents: Data(), attributes: [.posixPermissions: 0o755]))
        #endif

        let arguments = try Compiler.Products(directory: directory).plugins(["Some Plugin"])

        #expect(arguments.first == "-load-plugin-executable")
        #expect(arguments.last?.hasSuffix("#Some_Plugin") == true)
    }

    @Test
    func `A run accepts the largest time limit`() throws {
        let run = try Compiler.run(["--version"], timeout: Duration(attoseconds: .max))
        #expect(run.succeeded, "\(run.output)")
    }

    @Test(
        arguments: [
            ("error: cannot find 'value' in scope\n", true),
            ("error: no such module 'Missing'\n", false),
            ("no such", true),
            ("", true),
        ] as [(String, Bool)]
    )
    func `A run is resolved unless its output names a module that was not found`(output: String, resolved: Bool) {
        #expect(Compiler.Run(status: 1, signalled: false, output: output).resolved == resolved)
        #expect(Compiler.Laws.resolution(output))
    }

    @Test(
        arguments: [
            (0, false), (1, false), (11, true), (6, true),
        ] as [(Int32, Bool)]
    )
    func `A run succeeds or is rejected only when it exited`(status: Int32, signalled: Bool) {
        #expect(Compiler.Laws.outcome(Compiler.Run(status: status, signalled: signalled, output: "")))
    }

    @Test
    func `Build products are not found above a directory that holds no such module`() {
        let bundle = Bundle(for: Anchor.self)
        #expect(throws: Compiler.Error.missing("No_Such_Module.swiftmodule")) {
            try Compiler.Products(holding: "No Such Module", above: bundle)
        }
        #expect(Compiler.Laws.termination("No Such Module", above: bundle))
    }

    @Test
    func `Build products are found in the nearest directory above that holds the module`() throws {
        let bundle = Bundle(for: Anchor.self)
        let products = try Compiler.Products(holding: "Compiler", above: bundle)
        #expect(bundle.bundleURL.standardizedFileURL.path.hasPrefix(products.directory.path))
        #expect(Compiler.Laws.termination("Compiler", above: bundle))
        #expect(Compiler.Laws.termination("Compiler Test Support", above: bundle))
    }

    @Test(.hang)
    func `A source that imports a module over C modules compiles against the build products`() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("compiler-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent("Source.swift")
        try Data("import Compiler_Shimmed\nlet value: Int32 = shimmed()\n".utf8).write(to: file)
        let products = try Compiler.Products(holding: "Compiler Shimmed", above: Bundle(for: Anchor.self))

        let run = try Compiler.run(["-typecheck", "-module-name", "Source"] + products.search + [file.path])

        #expect(run.succeeded, "\(run.output)")
        #expect(shimmed() == 3)
    }

    @Test(.hang)
    func `Build products of a module that was built twice name the module maps of the searched one`() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("compiler-\(UUID().uuidString)")
        let modules = directory.appendingPathComponent("Modules")
        try FileManager.default.createDirectory(at: modules, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        try Data().write(to: modules.appendingPathComponent("Twice.swiftmodule"))
        let description = """
            {"swiftCommands": {
              "host": {"moduleOutputPath": "/build/Modules-tool/Twice.swiftmodule", "otherArguments": ["-fmodule-map-file=/host.modulemap"]},
              "other": {"moduleOutputPath": "/build/Modules/Other.swiftmodule", "otherArguments": ["-fmodule-map-file=/other.modulemap"]},
              "target": {"moduleOutputPath": "/build/Modules/Twice.swiftmodule", "otherArguments": ["-g", "-fmodule-map-file=/target.modulemap"]}
            }}
            """
        try Data(description.utf8).write(to: directory.appendingPathComponent("description.json"))
        let bundle = try #require(Bundle(path: directory.path))

        let products = try Compiler.Products(holding: "Twice", above: bundle)

        #expect(products.maps == ["/target.modulemap"])
        #expect(products.modules.lastPathComponent == "Modules")
    }
}

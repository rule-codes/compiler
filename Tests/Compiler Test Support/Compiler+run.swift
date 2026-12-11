import Foundation

#if canImport(Darwin)
    import Darwin
#elseif canImport(Glibc)
    import Glibc
#elseif canImport(Musl)
    import Musl
#endif

extension Compiler {
    public static func run(
        _ arguments: [String],
        timeout: Duration = .seconds(120)
    ) throws(Compiler.Error) -> Compiler.Run {
        let process = Process()
        let pipe = Pipe()
        #if os(macOS)
            process.executableURL = URL(fileURLWithPath: "/usr/bin/xcrun")
            process.arguments = ["swiftc"] + arguments
        #elseif os(Windows)
            let environment = ProcessInfo.processInfo.environment
            let search = environment["PATH"] ?? environment["Path"] ?? ""
            let compiler = search.split(separator: ";")
                .lazy
                .map { URL(fileURLWithPath: String($0)).appendingPathComponent("swiftc.exe") }
                .first { FileManager.default.fileExists(atPath: $0.path) }
            guard let compiler else { throw .launch("swiftc.exe is not on the PATH") }
            process.executableURL = compiler
            process.arguments = arguments
        #else
            process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
            process.arguments = ["swiftc"] + arguments
        #endif
        process.standardOutput = pipe
        process.standardError = pipe
        do {
            try process.run()
        } catch {
            throw .launch("\(error)")
        }
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: timeout)
        let watchdog = DispatchWorkItem {
            guard process.isRunning else { return }
            #if os(Windows)
                process.terminate()
            #else
                _ = kill(process.processIdentifier, SIGKILL)
            #endif
        }
        let seconds = Double(timeout.components.seconds) + Double(timeout.components.attoseconds) / 1e18
        DispatchQueue.global().asyncAfter(deadline: .now() + seconds, execute: watchdog)
        defer { watchdog.cancel() }
        let output = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        process.waitUntilExit()
        let signalled = process.terminationReason == .uncaughtSignal
        if signalled && clock.now >= deadline {
            throw .timeout(output)
        }
        return Compiler.Run(status: process.terminationStatus, signalled: signalled, output: output)
    }
}

public import Foundation

extension Compiler {

    @frozen
    public enum Laws {}
}

extension Compiler.Laws {

    @inlinable
    public static func outcome(_ run: Compiler.Run) -> Bool {
        run.signalled ? !run.succeeded && !run.rejected : run.succeeded != run.rejected
    }

    @inlinable
    public static func resolution(_ output: String) -> Bool {
        let missing = output + "error: no such module 'Missing'\n"
        return !Compiler.Run(status: 1, signalled: false, output: missing).resolved
    }

    @inlinable
    public static func termination(_ module: String, above bundle: Bundle) -> Bool {
        let name = module.replacingOccurrences(of: " ", with: "_") + ".swiftmodule"
        do throws(Compiler.Error) {
            let products = try Compiler.Products(holding: module, above: bundle)
            let start = bundle.bundleURL.standardizedFileURL.pathComponents
            let found = products.directory.pathComponents
            let holds =
                FileManager.default.fileExists(atPath: products.directory.appendingPathComponent(name).path)
                || FileManager.default.fileExists(
                    atPath: products.directory.appendingPathComponent("Modules").appendingPathComponent(name).path
                )
            return holds && start.starts(with: found)
        } catch {
            return error == .missing(name)
        }
    }
}

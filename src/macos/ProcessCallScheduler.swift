import Cocoa

/// Off-main scheduler for blocking process & sysctl queries. Sibling of `AXCallScheduler` (Accessibility)
/// and `CGSCallScheduler` (WindowServer). Runs the work off the main thread and delivers results on main.
class ProcessCallScheduler {
    // 2 keeps the thread budget lean (see BackgroundWork); the startup burst of classifications still
    // drains in well under a second, and it runs async so it never blocks launch.
    private static let queue = LabeledOperationQueue("processCall", .userInitiated, 2)

    #if DEBUG
    // read-only handle for the "Live queue graph" sampler (DebugMenu); keeps `queue` private otherwise
    static var debugQueue: LabeledOperationQueue { queue }
    #endif

    static func frontmostPid(_ thenMain: @escaping (pid_t?) -> Void) {
        queue.addOperation {
            let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier
            DispatchQueue.main.async { thenMain(pid) }
        }
    }

    static func aeroSpaceWindows(_ thenMain: @escaping ([CGWindowID: AeroSpaceWindow]) -> Void) {
        queue.addOperation {
            guard let mapping = queryAeroSpaceWindows() else { return }
            DispatchQueue.main.async { thenMain(mapping) }
        }
    }

    private static func queryAeroSpaceWindows() -> [CGWindowID: AeroSpaceWindow]? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/opt/homebrew/bin/aerospace")
        process.arguments = ["list-windows", "--all", "--format", "%{window-id},%{monitor-id},%{workspace}"]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            Logger.warning { "Failed to run AeroSpace window query: \(error)" }
            return nil
        }
        DispatchQueue.global().asyncAfter(deadline: .now() + 2) { [weak process] in
            if let process, process.isRunning { process.terminate() }
        }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0, let output = String(data: data, encoding: .utf8) else {
            Logger.warning { "AeroSpace window query failed with status \(process.terminationStatus)" }
            return nil
        }
        return AeroSpaceWindow.parse(output)
    }

    /// Whether a pid is a real, switchable application. The XPC / zombie / emulator checks behind this do
    /// process & sysctl IPC, so we run them off-main and deliver the verdict on main.
    static func isActualApplication(_ pid: pid_t, _ bundleId: String?, thenMain: @escaping (Bool) -> Void) {
        queue.addOperation {
            let verdict = ApplicationDiscriminator.isActualApplication(pid, bundleId)
            DispatchQueue.main.async { thenMain(verdict) }
        }
    }
}

import Darwin
import Foundation
import CalMeCore

/// Serves MCP on a Unix socket only Sean's user can open (mode 0600, peer uid checked). No network port.
final class SocketHost: @unchecked Sendable {
    static var path: String { URL.applicationSupportDirectory.appending(path: "CalMe/mcp.sock").path }

    private let makeHandler: @MainActor () -> MCPHandler
    private var listenFD: Int32 = -1

    init(makeHandler: @escaping @MainActor () -> MCPHandler) { self.makeHandler = makeHandler }

    /// Starts listening; returns a readable error instead of throwing so Settings can show it.
    func start() -> String? {
        let path = Self.path
        try? FileManager.default.createDirectory(atPath: (path as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
        unlink(path) // a stale socket from a previous run

        let fd = socket(AF_UNIX, SOCK_STREAM, 0)
        guard fd >= 0 else { return "socket() failed: \(String(cString: strerror(errno)))" }
        var addr = sockaddr_un()
        addr.sun_family = sa_family_t(AF_UNIX)
        let bytes = Array(path.utf8CString)
        guard bytes.count <= MemoryLayout.size(ofValue: addr.sun_path) else { close(fd); return "Socket path is too long." }
        withUnsafeMutableBytes(of: &addr.sun_path) { raw in
            bytes.withUnsafeBytes { raw.copyMemory(from: $0) }
        }
        let oldMask = umask(0o177) // the socket file is created owner-only, with no window before chmod
        let bound = withUnsafePointer(to: &addr) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(fd, $0, socklen_t(MemoryLayout<sockaddr_un>.size)) }
        }
        umask(oldMask)
        guard bound == 0 else { close(fd); return "bind() failed: \(String(cString: strerror(errno)))" }
        chmod(path, 0o600)
        guard listen(fd, 8) == 0 else { close(fd); return "listen() failed: \(String(cString: strerror(errno)))" }
        listenFD = fd

        Thread.detachNewThread { [self] in
            while true {
                let client = accept(fd, nil, nil)
                guard client >= 0 else { if errno == EINTR { continue } else { break } }
                var uid = uid_t(), gid = gid_t()
                guard getpeereid(client, &uid, &gid) == 0, uid == getuid() else { close(client); continue }
                Task { await self.serve(client) }
            }
        }
        return nil
    }

    private func serve(_ fd: Int32) async {
        let handler = await MainActor.run { makeHandler() }
        let handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
        do {
            for try await line in handle.bytes.lines {
                guard line.utf8.count <= 1_000_000 else { break } // refuse absurd messages
                if let response = await handler.handle(line: line) {
                    try handle.write(contentsOf: Data((response + "\n").utf8))
                }
            }
        } catch {
            // The client went away; nothing to clean up beyond closing.
        }
    }
}

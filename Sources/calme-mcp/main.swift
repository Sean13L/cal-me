// calme-mcp: relays MCP JSON-RPC between stdio (an AI client) and the running CalMe app's private socket.
// Usage: calme-mcp [--propose]   (--propose: changes wait for approval in CalMe instead of applying)
import Darwin
import Foundation

let path = URL.applicationSupportDirectory.appending(path: "CalMe/mcp.sock").path

let fd = socket(AF_UNIX, SOCK_STREAM, 0)
var addr = sockaddr_un()
addr.sun_family = sa_family_t(AF_UNIX)
withUnsafeMutableBytes(of: &addr.sun_path) { raw in
    Array(path.utf8CString).withUnsafeBytes { raw.copyMemory(from: UnsafeRawBufferPointer(rebasing: $0.prefix(raw.count))) }
}
let connected = withUnsafePointer(to: &addr) {
    $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { connect(fd, $0, socklen_t(MemoryLayout<sockaddr_un>.size)) }
}
guard fd >= 0, connected == 0 else {
    FileHandle.standardError.write(Data("CalMe isn't running. Open CalMe and try again.\n".utf8))
    exit(1)
}

@Sendable func send(_ s: String) {
    var bytes = Array(s.utf8)
    while !bytes.isEmpty {
        let n = write(fd, bytes, bytes.count)
        if n <= 0 { return }
        bytes.removeFirst(n)
    }
}

if CommandLine.arguments.contains("--propose") { send("{\"calme_mode\":\"propose\"}\n") }

// stdin → app. When the client closes stdin, finish sending and let the app close the connection.
Thread.detachNewThread {
    while let line = readLine(strippingNewline: false) { send(line.hasSuffix("\n") ? line : line + "\n") }
    shutdown(fd, SHUT_WR)
}

// app → stdout, until the app closes the connection.
var buffer = [UInt8](repeating: 0, count: 65_536)
while true {
    let n = read(fd, &buffer, buffer.count)
    if n <= 0 { break }
    FileHandle.standardOutput.write(Data(buffer[0..<n]))
}
exit(0)

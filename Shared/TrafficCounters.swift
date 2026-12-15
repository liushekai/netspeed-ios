import Foundation

struct TrafficCounters {
    var received: UInt64 = 0
    var sent: UInt64 = 0
}

enum NetworkTraffic {
    static func counters() -> TrafficCounters {
        interfaceCounters().values.reduce(TrafficCounters()) {
            TrafficCounters(received: $0.received + $1.received,
                            sent: $0.sent + $1.sent)
        }
    }

    static func interfaceCounters() -> [String: TrafficCounters] {
        var result: [String: TrafficCounters] = [:]
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else { return result }
        defer { freeifaddrs(ifaddr) }

        var ptr: UnsafeMutablePointer<ifaddrs>? = first
        while let current = ptr {
            defer { ptr = current.pointee.ifa_next }
            guard let addr = current.pointee.ifa_addr,
                  addr.pointee.sa_family == UInt8(AF_LINK),
                  current.pointee.ifa_flags & UInt32(IFF_UP) != 0,
                  let data = current.pointee.ifa_data else { continue }
            let name = String(cString: current.pointee.ifa_name)
            guard name.hasPrefix("en") || name.hasPrefix("pdp_ip") else { continue }
            let stats = data.assumingMemoryBound(to: if_data.self).pointee
            result[name] = TrafficCounters(
                received: UInt64(stats.ifi_ibytes),
                sent: UInt64(stats.ifi_obytes))
        }
        return result
    }
}

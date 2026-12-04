import Observation

/// One observable flag per key. Observation tracks whole properties, so a view asking "is *this* block selected?"
/// of `selectedEventID` redraws whenever anything is selected; asking its own flag, only when its answer changes.
@MainActor public final class Marks {
    public init() {}
    @Observable public final class Flag { public var on = false }
    // shortcut: flags are never pruned (one tiny object per key shown this session); prune if keys ever churn by the thousand.
    private var flags: [String: Flag] = [:]
    private var lit: Set<String> = []

    public func flag(_ key: String) -> Flag {
        if let f = flags[key] { return f }
        let f = Flag()
        f.on = lit.contains(key)
        flags[key] = f
        return f
    }
    public func isOn(_ key: String) -> Bool { flag(key).on }

    public func show(_ key: String?) { show(key.map { [$0] } ?? []) }
    public func show(_ keys: Set<String>) {
        for k in lit.subtracting(keys) { flags[k]?.on = false }
        for k in keys.subtracting(lit) { flags[k]?.on = true }
        lit = keys
    }
}

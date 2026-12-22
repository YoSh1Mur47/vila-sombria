/// Número curto para botões: `1,2 mil`, `3,4 M`, `5 mM` (mil milhões), `7 B` (biliões).
/// Arredonda para baixo, para nunca mostrar mais ouro do que há.
public func shortNumber(_ value: Double) -> String {
    let units: [(size: Double, name: String)] = [(1e12, " B"), (1e9, " mM"), (1e6, " M"), (1e3, " mil")]
    let unit = units.first { value >= $0.size } ?? (1, "")
    let scaled = value / unit.size
    let whole = Int(scaled)
    let tenth = Int(scaled * 10) % 10
    guard whole < 100, tenth > 0, unit.size > 1 else { return "\(whole)\(unit.name)" }
    return "\(whole),\(tenth)\(unit.name)"
}

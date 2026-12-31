import Foundation

public enum Dormido: String, Codable, CaseIterable, Sendable { case fuera, cuarto, cama }

public struct Tarea: Codable, Hashable, Identifiable, Sendable {
    public let id: UUID
    public var texto: String
    public var hecha: Bool
    public init(_ texto: String, hecha: Bool = false, id: UUID = UUID()) { self.id = id; self.texto = texto; self.hecha = hecha }
}

public struct Noche: Codable, Hashable, Identifiable, Sendable {
    /// Año, mes y día de la tarde en que empieza, como «2026-12-31».
    public let id: String
    public var tareas: [Tarea] = []
    public var colgado: Date?
    public var dormido: Dormido?
}

public struct Libro: Codable, Equatable, Sendable {
    public private(set) var noches: [Noche] = []
    /// Minutos desde medianoche.
    public var hora = 23 * 60
    public var sitio = "la cocina"
    public var avisar = false
    public init() {}

    /// La noche dura hasta mediodía: a las dos de la mañana y al despertarse es todavía la de ayer.
    public static func clave(_ f: Date, _ c: Calendar) -> String {
        let d = c.dateComponents([.year, .month, .day], from: c.date(byAdding: .hour, value: -12, to: f) ?? f)
        return String(format: "%04d-%02d-%02d", d.year ?? 0, d.month ?? 0, d.day ?? 0)
    }

    /// Toca la pantalla de la noche desde tres horas antes de acostarse hasta cinco horas después.
    public func esDeNoche(_ f: Date, _ c: Calendar) -> Bool {
        let d = c.dateComponents([.hour, .minute], from: f)
        let pasan = ((d.hour ?? 0) * 60 + (d.minute ?? 0) - hora + 180 + 2880) % 1440
        return pasan < 480
    }

    /// Media hora antes de acostarse.
    public var horaDeAviso: (hora: Int, minuto: Int) { let m = (hora - 30 + 1440) % 1440; return (m / 60, m % 60) }

    public func noche(_ id: String) -> Noche { noches.first { $0.id == id } ?? Noche(id: id) }
    public mutating func cambiar(_ id: String, _ f: (inout Noche) -> Void) {
        var n = noche(id); f(&n)
        if let i = noches.firstIndex(where: { $0.id == id }) { noches[i] = n } else {
            noches.append(n); noches.sort { $0.id < $1.id }
            if noches.count > 800 { noches.removeFirst(noches.count - 800) }
        }
    }

    /// La última noche, vista por la mañana o durante el día: por la tarde sigue sirviendo su lista.
    public func ultima(_ f: Date, _ c: Calendar) -> String {
        let hoy = Self.clave(f, c)
        if c.component(.hour, from: f) < 12 { return hoy }
        return Self.clave(c.date(byAdding: .day, value: -1, to: f) ?? f, c)
    }

    /// De las últimas noches contestadas, en cuántas durmió fuera.
    public func balance(_ n: Int) -> (contestadas: Int, fuera: Int) {
        let u = noches.filter { $0.dormido != nil }.suffix(n)
        return (u.count, u.count { $0.dormido == .fuera })
    }
}

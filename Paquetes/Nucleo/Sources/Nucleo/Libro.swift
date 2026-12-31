import Foundation

public enum Dormido: String, Codable, CaseIterable, Sendable { case fuera, cuarto, cama }

public struct Tarea: Codable, Hashable, Identifiable, Sendable {
    public let id: UUID
    public var texto: String
    public var hecha: Bool
    public init(_ texto: String, hecha: Bool = false, id: UUID = UUID()) { self.id = id; self.texto = texto; self.hecha = hecha }
    public init(from d: any Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        self.init(try c.decode(String.self, forKey: .texto), hecha: (try? c.decode(Bool.self, forKey: .hecha)) ?? false, id: (try? c.decode(UUID.self, forKey: .id)) ?? UUID())
    }
}

/// Un elemento estropeado se salta y no se lleva por delante a los demás.
private struct Quiza<T: Decodable>: Decodable {
    let valor: T?
    init(from d: any Decoder) throws { valor = try? T(from: d) }
}

public struct Noche: Codable, Hashable, Identifiable, Sendable {
    /// Año, mes y día de la tarde en que empieza, como «2026-12-31».
    public let id: String
    public var tareas: [Tarea] = []
    public var colgado: Date?
    public var dormido: Dormido?
    init(id: String) { self.id = id }
    public init(from d: any Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        tareas = ((try? c.decode([Quiza<Tarea>].self, forKey: .tareas)) ?? []).compactMap(\.valor)
        colgado = try? c.decode(Date.self, forKey: .colgado)
        dormido = try? c.decode(Dormido.self, forKey: .dormido)
    }
}

public struct Libro: Codable, Equatable, Sendable {
    public private(set) var noches: [Noche] = []
    /// Minutos desde medianoche.
    public var hora = 23 * 60
    public var sitio = "la cocina"
    public var avisar = false
    public init() {}
    public init(from d: any Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        // Sin noches no es un libro: que se aparte el fichero.
        var vistas = Set<String>()
        noches = try c.decode([Quiza<Noche>].self, forKey: .noches).compactMap(\.valor).filter { vistas.insert($0.id).inserted }.sorted { $0.id < $1.id }
        if let h = try? c.decode(Int.self, forKey: .hora), (0..<1440).contains(h) { hora = h }
        if let s = try? c.decode(String.self, forKey: .sitio), !s.isEmpty { sitio = s }
        avisar = (try? c.decode(Bool.self, forKey: .avisar)) ?? false
    }

    /// Para que encaje en «Ahora déjame en …»: sin el «en», sin punto y con el artículo en minúscula. `nil` si no queda nada.
    public static func sitioLimpio(_ x: String) -> String? {
        var p = x.split(whereSeparator: \.isWhitespace).map(String.init)
        if p.count > 1, p[0].lowercased() == "en" { p.removeFirst() }
        if let a = p.first?.lowercased(), ["el", "la", "los", "las", "un", "una", "mi", "casa"].contains(a) { p[0] = a }
        var s = p.joined(separator: " ")
        while s.hasSuffix(".") { s.removeLast() }
        s = String(s.prefix(40)).trimmingCharacters(in: .whitespaces)
        return s.isEmpty ? nil : s
    }

    /// La noche dura hasta mediodía: a las dos de la mañana y al despertarse es todavía la de ayer.
    /// Se mira la hora del reloj: restar doce horas falla los días en que cambia la hora.
    public static func clave(_ f: Date, _ c: Calendar) -> String {
        let tarde = c.component(.hour, from: f) < 12 ? c.date(byAdding: .day, value: -1, to: f) ?? f : f
        let d = c.dateComponents([.year, .month, .day], from: tarde)
        return String(format: "%04d-%02d-%02d", d.year ?? 0, d.month ?? 0, d.day ?? 0)
    }

    /// Toca la pantalla de la noche desde tres horas antes de acostarse hasta cinco horas después.
    public func esDeNoche(_ f: Date, _ c: Calendar) -> Bool {
        let d = c.dateComponents([.hour, .minute], from: f)
        let pasan = ((d.hour ?? 0) * 60 + (d.minute ?? 0) - hora + 180 + 2880) % 1440
        return pasan < 480
    }

    /// La pantalla de «déjame en la cocina» vale para esa noche. Al volver por la mañana toca ver la lista.
    public func sigueColgado(desde: Date, _ f: Date, _ c: Calendar) -> Bool {
        Self.clave(desde, c) == Self.clave(f, c) && (esDeNoche(f, c) || abs(f.timeIntervalSince(desde)) < 1800)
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

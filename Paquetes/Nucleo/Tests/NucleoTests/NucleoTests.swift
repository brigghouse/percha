import Foundation
import Testing
@testable import Nucleo

let cal: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Madrid")!; return c }()
func f(_ d: Int, _ h: Int, _ m: Int = 0) -> Date { cal.date(from: DateComponents(year: 2026, month: 12, day: d, hour: h, minute: m))! }

@Test func laNocheEsLaMismaHastaMediodia() {
    #expect(Libro.clave(f(30, 22), cal) == "2026-12-30")
    #expect(Libro.clave(f(31, 2), cal) == "2026-12-30")
    #expect(Libro.clave(f(31, 9), cal) == "2026-12-30")
    #expect(Libro.clave(f(31, 13), cal) == "2026-12-31")
    #expect(Libro().ultima(f(31, 9), cal) == "2026-12-30")
    #expect(Libro().ultima(f(31, 17), cal) == "2026-12-30")
}

@Test func cuandoTocaLaPantallaDeNoche() {
    var l = Libro()
    for (h, si) in [(19, false), (20, true), (23, true), (0, true), (3, true), (4, false), (8, false)] { #expect(l.esDeNoche(f(30, h), cal) == si, "\(h)") }
    l.hora = 60 // la una de la madrugada
    for (h, si) in [(21, false), (22, true), (5, true), (6, false)] { #expect(l.esDeNoche(f(30, h), cal) == si, "\(h)") }
    #expect(l.horaDeAviso == (0, 30))
    l.hora = 0
    #expect(l.horaDeAviso == (23, 30))
}

@Test func balanceSoloDeLasContestadas() {
    var l = Libro()
    l.cambiar("2026-12-02") { $0.dormido = .fuera }
    l.cambiar("2026-12-01") { $0.dormido = .cama }
    l.cambiar("2026-12-03") { $0.tareas = [Tarea("Llamar al taller")] }
    #expect(l.noches.map(\.id) == ["2026-12-01", "2026-12-02", "2026-12-03"])
    #expect(l.balance(14) == (2, 1))
    #expect(l.balance(1) == (1, 1))
}

@Test func guardarYLeer() throws {
    let a = Almacen(carpeta: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
    var l = Libro(); l.sitio = "el pasillo"; l.cambiar("2026-12-30") { $0.tareas = [Tarea("Pan", hecha: true)]; $0.colgado = f(30, 23) }
    try a.guardar(l); #expect(a.leer() == l)
    try a.borrar(); #expect(a.leer() == Libro())
}

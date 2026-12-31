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

/// Los días en que cambia la hora, el mediodía sigue siendo el mediodía. España cambia el 29 de marzo y el 25 de octubre de 2026.
@Test func cambioDeHora() {
    func g(_ mes: Int, _ d: Int, _ h: Int, _ m: Int) -> Date { cal.date(from: DateComponents(year: 2026, month: mes, day: d, hour: h, minute: m))! }
    #expect(Libro.clave(g(3, 29, 11, 59), cal) == "2026-03-28")
    #expect(Libro.clave(g(3, 29, 12, 30), cal) == "2026-03-29")
    #expect(Libro.clave(g(10, 25, 11, 30), cal) == "2026-10-24")
    #expect(Libro.clave(g(10, 25, 12, 0), cal) == "2026-10-25")
    #expect(Libro.clave(g(1, 1, 1, 0), cal) == "2025-12-31")
    #expect(Libro().ultima(g(10, 25, 11, 30), cal) == Libro().ultima(g(10, 25, 18, 0), cal))
}

/// La hora del reloj de donde se está: la misma noche en Madrid es ya otra en Tokio.
@Test func zonaHoraria() {
    var tokio = cal; tokio.timeZone = TimeZone(identifier: "Asia/Tokyo")!
    #expect(Libro.clave(f(30, 22), tokio) == "2026-12-30")
    #expect(Libro.clave(f(31, 5), tokio) == "2026-12-31")
    #expect(Libro().esDeNoche(f(30, 14), tokio) && !Libro().esDeNoche(f(30, 14), cal))
}

@Test func porLaManianaYaNoEstaColgado() {
    var l = Libro()
    #expect(l.sigueColgado(desde: f(30, 23), f(31, 2), cal))
    #expect(!l.sigueColgado(desde: f(30, 23), f(31, 8), cal))
    #expect(!l.sigueColgado(desde: f(30, 23), f(31, 23), cal), "otra noche")
    #expect(l.sigueColgado(desde: f(30, 17), f(30, 17, 10), cal), "la siesta también vale")
    l.hora = 60
    #expect(l.sigueColgado(desde: f(31, 1), f(31, 5), cal))
}

@Test func elSitioEncajaEnLaFrase() {
    for (x, y) in [("La cocina", "la cocina"), (" En el pasillo. ", "el pasillo"), ("en", "en"), ("Casa de Ana", "casa de Ana"), ("la  entrada", "la entrada"), (" . ", nil), ("", nil)] {
        #expect(Libro.sitioLimpio(x) == y, "\(x)")
    }
    #expect(Libro.sitioLimpio(String(repeating: "a", count: 90))?.count == 40)
}

/// Un dato raro no borra lo demás, y un fichero que no se entiende se aparta.
@Test func datosCorruptos() throws {
    let a = Almacen(carpeta: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
    try a.guardar(Libro())
    let fichero = a.carpeta.appendingPathComponent("libro.json"), copia = a.carpeta.appendingPathComponent("libro-ilegible.json")
    try Data(#"{"hora":99999,"noches":[{"id":"2026-12-02","dormido":"nevera","tareas":[{"texto":"Pan"},{"x":1}]},7,{"id":"2026-12-01","dormido":"fuera"},{"id":"2026-12-01"}]}"#.utf8).write(to: fichero)
    let l = a.leer()
    #expect(l.hora == 1380 && l.sitio == "la cocina" && !l.avisar)
    #expect(l.noches.map(\.id) == ["2026-12-01", "2026-12-02"])
    #expect(l.noche("2026-12-01").dormido == .fuera && l.noche("2026-12-02").dormido == nil)
    #expect(l.noche("2026-12-02").tareas.map(\.texto) == ["Pan"])
    for malo in ["", "{", "{}", "[]"] {
        try Data(malo.utf8).write(to: fichero)
        #expect(a.leer() == Libro()); #expect(try Data(contentsOf: copia) == Data(malo.utf8))
    }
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

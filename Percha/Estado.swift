import Foundation
import Nucleo
import Observation
import UserNotifications

@MainActor @Observable
final class Estado {
    static let compartido = Estado()
    private(set) var libro: Libro
    private(set) var deNoche = false
    var colgado = false
    var falloAlGuardar = false
    private(set) var ahora = Date.now
    private let almacen: Almacen
    private let cal = Calendar.current

    private init() {
        var carpeta = URL.applicationSupportDirectory.appending(path: "Percha")
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-limpio") { carpeta = URL.temporaryDirectory.appending(path: UUID().uuidString) }
        #endif
        almacen = Almacen(carpeta: carpeta)
        libro = almacen.leer()
        #if DEBUG
        if args.contains("-ejemplo") { ponerEjemplo() }
        #endif
        mirarHora()
    }

    var estaNoche: String { Libro.clave(ahora, cal) }
    var nochePasada: String { libro.ultima(ahora, cal) }

    func mirarHora() {
        ahora = .now
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        for (a, h) in [("-noche", 22), ("-dia", 9)] where args.contains(a) { ahora = cal.date(bySettingHour: h, minute: 30, second: 0, of: .now) ?? .now }
        #endif
        deNoche = libro.esDeNoche(ahora, cal)
    }
    func alternar() { deNoche.toggle() }

    func cambiar(_ f: (inout Libro) -> Void) {
        var l = libro; f(&l)
        guard l != libro else { return }
        libro = l
        do { try almacen.guardar(l) } catch { falloAlGuardar = true }
    }
    func colgar() {
        let id = estaNoche
        cambiar { $0.cambiar(id) { n in n.colgado = .now; n.tareas.removeAll { $0.texto.trimmingCharacters(in: .whitespaces).isEmpty } } }
        colgado = true
    }
    func borrarTodo() {
        do { try almacen.borrar(); libro = Libro(); Avisos.quitar() } catch { falloAlGuardar = true }
    }

    #if DEBUG
    private func ponerEjemplo() {
        for i in 1...12 {
            let id = Libro.clave(cal.date(byAdding: .day, value: -i, to: .now) ?? .now, cal)
            libro.cambiar(id) { $0.dormido = [.fuera, .fuera, .cuarto, .fuera, .cama, .fuera][i % 6] }
        }
        let t = ["Llamar al taller antes de las 11", "Enviar la factura de diciembre", "Comprar pilas para el mando"].map { Tarea($0) }
        for h in [22, 9] {
            let d = cal.date(bySettingHour: h, minute: 30, second: 0, of: .now) ?? .now
            libro.cambiar(Libro.clave(d, cal)) { $0.tareas = t; $0.dormido = nil }
        }
    }
    #endif
}

enum Avisos {
    /// Un aviso al día, media hora antes de acostarse. Devuelve si hay permiso.
    static func poner(_ l: Libro) async -> Bool {
        let c = UNUserNotificationCenter.current()
        guard (try? await c.requestAuthorization(options: [.alert, .sound])) == true else { return false }
        let t = UNMutableNotificationContent()
        t.title = "Hora de colgar el móvil"
        t.body = "Apunta lo de mañana y déjalo en \(l.sitio)."
        var d = DateComponents(); d.hour = l.horaDeAviso.hora; d.minute = l.horaDeAviso.minuto
        c.removeAllPendingNotificationRequests()
        do { try await c.add(UNNotificationRequest(identifier: "noche", content: t, trigger: UNCalendarNotificationTrigger(dateMatching: d, repeats: true))) } catch { return false }
        return true
    }
    static func quitar() { UNUserNotificationCenter.current().removeAllPendingNotificationRequests() }
}

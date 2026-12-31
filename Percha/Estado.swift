import Foundation
import Nucleo
import Observation
import OSLog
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
    /// El iPhone no deja avisar aunque aquí esté pedido.
    private(set) var avisosCerrados = false
    @ObservationIgnored private var cola: Task<Bool, Never>?
    @ObservationIgnored private var elegida: (noche: Bool, cuando: Date)?
    @ObservationIgnored private var colgadoDesde = Date.now
    /// Se pide cada vez: al viajar cambia la zona horaria con la app abierta.
    private var cal: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = .current; return c }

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

    private var reloj: Date {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        for (a, h) in [("-noche", 22), ("-dia", 9)] where args.contains(a) { return cal.date(bySettingHour: h, minute: 30, second: 0, of: .now) ?? .now }
        #endif
        return .now
    }
    func mirarHora() {
        ahora = reloj
        // Lo que se elige a mano se respeta un rato: se puede salir a mirar algo y volver a la misma pantalla.
        if let e = elegida, (0..<600).contains(Date.now.timeIntervalSince(e.cuando)) { deNoche = e.noche } else { elegida = nil; deNoche = libro.esDeNoche(ahora, cal) }
        if colgado, !libro.sigueColgado(desde: colgadoDesde, ahora, cal) { colgado = false }
    }
    func alternar() { ver(noche: !deNoche) }
    func ver(noche: Bool) { deNoche = noche; elegida = (noche, .now) }

    func cambiar(_ f: (inout Libro) -> Void) {
        var l = libro; f(&l)
        guard l != libro else { return }
        libro = l
        do { try almacen.guardar(l) } catch { falloAlGuardar = true }
    }
    func colgar() {
        let id = estaNoche
        cambiar { $0.cambiar(id) { n in n.colgado = .now; n.tareas.removeAll { $0.texto.trimmingCharacters(in: .whitespaces).isEmpty } } }
        colgadoDesde = reloj; colgado = true
    }
    func borrarTodo() {
        do { try almacen.borrar(); libro = Libro(); ponerAvisos() } catch { falloAlGuardar = true }
    }

    /// Deja programado lo que diga el libro. De uno en uno: al girar la rueda de la hora se pide muchas veces seguidas y vale la última.
    /// Se repite al abrir la app, por si el permiso se dio o se quitó en Ajustes del iPhone.
    @discardableResult
    func ponerAvisos() -> Task<Bool, Never> {
        let antes = cola
        let t = Task {
            _ = await antes?.value
            guard libro.avisar else { Avisos.quitar(); avisosCerrados = false; return true }
            let permiso = await Avisos.permiso()
            // Mientras se contestaba al permiso puede haber cambiado.
            guard libro.avisar else { Avisos.quitar(); avisosCerrados = false; return true }
            let puesto = permiso ? await Avisos.poner(libro) : false
            avisosCerrados = !puesto
            return puesto
        }
        cola = t
        return t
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
    /// Solo pregunta la primera vez. Después devuelve lo que diga Ajustes del iPhone.
    static func permiso() async -> Bool { (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) == true }
    /// Un aviso al día, media hora antes de acostarse.
    static func poner(_ l: Libro) async -> Bool {
        let c = UNUserNotificationCenter.current()
        let t = UNMutableNotificationContent()
        t.title = "Hora de colgar el móvil"
        t.body = "Apunta lo de mañana y déjalo en \(l.sitio)."
        var d = DateComponents(); d.hour = l.horaDeAviso.hora; d.minute = l.horaDeAviso.minuto
        // Con el mismo identificador, el nuevo sustituye al anterior.
        do { try await c.add(UNNotificationRequest(identifier: "noche", content: t, trigger: UNCalendarNotificationTrigger(dateMatching: d, repeats: true))) } catch { return false }
        return true
    }
    /// Con la app abierta, el aviso ya ha hecho su trabajo: se quita del centro de notificaciones.
    static func recoger() {
        UNUserNotificationCenter.current().getDeliveredNotifications { llegados in
            #if DEBUG
            for x in llegados { Logger(subsystem: "percha", category: "aviso").notice("LLEGA \(x.request.content.title, privacy: .public)") }
            #endif
            if !llegados.isEmpty { UNUserNotificationCenter.current().removeAllDeliveredNotifications() }
        }
    }
    static func quitar() { UNUserNotificationCenter.current().removeAllPendingNotificationRequests() }
}

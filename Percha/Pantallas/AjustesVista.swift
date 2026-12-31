import Nucleo
import SwiftUI
import UIKit

struct AjustesVista: View {
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    @Environment(\.openURL) private var abrir
    @State private var preguntar = false
    @State private var sinPermiso = false
    @State private var sitio = ""

    private var hora: Binding<Date> {
        Binding(get: { Calendar.current.date(bySettingHour: estado.libro.hora / 60, minute: estado.libro.hora % 60, second: 0, of: .now) ?? .now },
                set: { d in
                    let c = Calendar.current.dateComponents([.hour, .minute], from: d)
                    estado.cambiar { $0.hora = (c.hour ?? 23) * 60 + (c.minute ?? 0) }
                    renovar()
                })
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("Me acuesto a las", selection: hora, displayedComponents: .hourAndMinute)
                    LabeledContent("Lo dejo en") { TextField("la cocina", text: $sitio).multilineTextAlignment(.trailing).textInputAutocapitalization(.never).onSubmit(guardarSitio) }
                    Toggle("Avisarme media hora antes", isOn: Binding(get: { estado.libro.avisar }, set: { si in avisar(si) }))
                    if estado.avisosCerrados { Button("Dar permiso en Ajustes del iPhone", action: ajustesDelIPhone).accessibilityIdentifier("ajustes.permiso") }
                } footer: { Text(estado.avisosCerrados ? "El iPhone no deja avisar a Perchero. Cuando le des permiso, el aviso se pone solo." : "Un solo aviso al día.") }
                Section("Antes de dejarlo fuera") {
                    Text("Si lo usas de despertador, sube el volumen o ponlo donde lo oigas. Te obliga a levantarte para pararlo.")
                    Text("Si alguien puede necesitarte de noche, deja el sonido activado y permite sus llamadas en el modo Descanso.")
                }
                Section("Privacidad") {
                    Text("Sin cuenta, sin anuncios y sin conexión. Lo que apuntas se queda en este iPhone.")
                    if let u = URL(string: "https://brigghouse.github.io/percha/privacidad.html") {
                        Link(destination: u) { Text("Política de privacidad").frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(.rect) }.accessibilityIdentifier("privacidad.enlace")
                    }
                }
                Section {
                    if let u = URL(string: "mailto:ian@brighousesec.com?subject=Perchero") { Link("Escribirnos", destination: u) }
                    Button("Borrar mis noches", role: .destructive) { preguntar = true }.accessibilityIdentifier("ajustes.borrar")
                }
            }
            .navigationTitle("Ajustes").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Listo") { guardarSitio(); cerrar() } } }
            .onAppear { sitio = estado.libro.sitio }
            .onDisappear { guardarSitio(); estado.mirarHora() }
            .alert("¿Borrar todo?", isPresented: $preguntar) {
                Button("Borrar", role: .destructive) { estado.borrarTodo(); sitio = estado.libro.sitio }
                Button("Cancelar", role: .cancel) {}
            } message: { Text("Se borran tus noches, tus listas y tus ajustes. No se puede deshacer.") }
            .alert("Sin permiso para avisarte", isPresented: $sinPermiso) {
                Button("Abrir Ajustes", action: ajustesDelIPhone)
                Button("Ahora no", role: .cancel) {}
            } message: { Text("Puedes darlo en Ajustes del iPhone, en Notificaciones.") }
        }
    }
    private func guardarSitio() {
        guard let s = Libro.sitioLimpio(sitio) else { sitio = estado.libro.sitio; return }
        sitio = s
        guard s != estado.libro.sitio else { return }
        estado.cambiar { $0.sitio = s }
        renovar()
    }
    private func renovar() { if estado.libro.avisar { estado.ponerAvisos() } }
    private func avisar(_ si: Bool) {
        estado.cambiar { $0.avisar = si }
        let t = estado.ponerAvisos()
        if si { Task { if await !t.value { sinPermiso = true } } }
    }
    private func ajustesDelIPhone() { if let u = URL(string: UIApplication.openNotificationSettingsURLString) { abrir(u) } }
}

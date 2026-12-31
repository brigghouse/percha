import SwiftUI

@main
struct PerchaApp: App {
    @State private var estado = Estado.compartido
    var body: some Scene { WindowGroup { RaizVista().environment(estado) } }
}

struct RaizVista: View {
    @Environment(Estado.self) private var estado
    @Environment(\.scenePhase) private var fase
    @State private var hoja: Hoja?
    enum Hoja: String, Identifiable { case ajustes, porque; var id: String { rawValue } }

    var body: some View {
        @Bindable var estado = estado
        let c = estado.deNoche ? Tono.noche : Tono.dia
        NavigationStack {
            Group { if estado.deNoche { NocheVista() } else { DiaVista() } }
                .background(c.fondo.ignoresSafeArea()).foregroundStyle(c.tinta)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button(estado.deNoche ? "Ver el día" : "Ver la noche", systemImage: estado.deNoche ? "sun.max" : "moon") { estado.alternar() }
                            .accessibilityIdentifier("raiz.alternar")
                    }
                    ToolbarItemGroup(placement: .topBarTrailing) {
                        Button("Por qué fuera del cuarto", systemImage: "questionmark") { hoja = .porque }.accessibilityIdentifier("raiz.porque")
                        Button("Ajustes", systemImage: "gearshape") { hoja = .ajustes }.accessibilityIdentifier("raiz.ajustes")
                    }
                }
        }
        .environment(\.tono, c).tint(c.tinta)
        // El color va con la hora, no con el modo oscuro: de noche siempre poca luz.
        .preferredColorScheme(estado.deNoche ? .dark : .light)
        .fullScreenCover(isPresented: $estado.colgado) { ColgadoVista() }
        .sheet(item: $hoja) { h in if h == .ajustes { AjustesVista() } else { PorQueVista() } }
        .onChange(of: fase) { _, f in if f == .active { estado.mirarHora(); Avisos.recoger(); if estado.libro.avisar { estado.ponerAvisos() } } }
        .alert("No se ha podido guardar", isPresented: $estado.falloAlGuardar) { Button("Vale", role: .cancel) {} } message: { Text("Puede que el iPhone esté sin espacio.") }
    }
}

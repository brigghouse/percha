import Nucleo
import SwiftUI

struct NocheVista: View {
    @Environment(Estado.self) private var estado
    @Environment(\.tono) private var t
    @Environment(\.scenePhase) private var fase
    @State private var nueva = ""
    @FocusState private var escribiendo: Bool
    private var id: String { estado.estaNoche }
    private var tareas: [Tarea] { estado.libro.noche(id).tareas }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("¿Qué te queda para mañana?").font(.ancha(.title)).accessibilityAddTraits(.isHeader)
                    Text("Sácatelo de la cabeza. Cuanto más concreto, mejor.").foregroundStyle(t.suave)
                }
                VStack(spacing: 0) {
                    ForEach(tareas) { x in
                        HStack(alignment: .firstTextBaseline) {
                            Text(x.texto).frame(maxWidth: .infinity, alignment: .leading)
                            Button { estado.cambiar { $0.cambiar(id) { $0.tareas.removeAll { $0.id == x.id } } } } label: {
                                Image(systemName: "xmark").font(.footnote.weight(.bold)).foregroundStyle(t.suave).frame(minWidth: 44, minHeight: 44).contentShape(.rect)
                            }
                            .accessibilityLabel("Quitar \(x.texto)")
                        }
                        .padding(.leading, 16)
                        t.fondo.frame(height: 1)
                    }
                    if tareas.count < 12 {
                        TextField("", text: $nueva, prompt: Text(tareas.isEmpty ? "Llamar al taller antes de las 11" : "Otra cosa").foregroundStyle(t.suave))
                            .focused($escribiendo).submitLabel(.next).onSubmit { apuntar(); escribiendo = true }
                            .padding(16).accessibilityLabel("Otra cosa para mañana").accessibilityIdentifier("noche.campo")
                    }
                }
                .background(t.caja, in: .rect(cornerRadius: 8))
            }
            .padding(24)
        }
        .scrollDismissesKeyboard(.interactively)
        // Lo que está a medio escribir no se pierde al bloquear el iPhone ni al pasar al día.
        .onChange(of: fase) { _, f in if f == .background { apuntar() } }
        .onDisappear { apuntar() }
        .safeAreaInset(edge: .bottom) {
            Button("Colgar el móvil") { apuntar(); escribiendo = false; estado.colgar() }.buttonStyle(BotonLleno())
                .padding(.horizontal, 24).padding(.vertical, 12).background(t.fondo).accessibilityIdentifier("noche.colgar")
        }
    }
    private func apuntar() {
        let x = nueva.trimmingCharacters(in: .whitespacesAndNewlines)
        nueva = ""
        guard !x.isEmpty else { return }
        estado.cambiar { $0.cambiar(id) { $0.tareas.append(Tarea(String(x.prefix(200)))) } }
    }
}

/// Casi a oscuras: lo último que se ve antes de soltar el móvil.
struct ColgadoVista: View {
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    private let t = Tono.noche

    var body: some View {
        // Con la letra al máximo puede no caber: entonces se desliza.
        ViewThatFits(in: .vertical) { contenido; ScrollView { contenido } }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(Color(0x0D0911).ignoresSafeArea()).foregroundStyle(t.tinta)
            .statusBarHidden().persistentSystemOverlays(.hidden)
    }
    private var contenido: some View {
        VStack(alignment: .leading, spacing: 16) {
            Spacer()
            Text("Ahora déjame en \(estado.libro.sitio).").font(.ancha(.largeTitle)).accessibilityAddTraits(.isHeader).accessibilityIdentifier("colgado.frase")
            Text(estado.libro.noche(estado.estaNoche).tareas.isEmpty ? "Buenas noches." : "Lo de mañana está apuntado. Buenas noches.").font(.title3).foregroundStyle(t.suave)
            Spacer()
            Button { cerrar() } label: { Text("Todavía no").font(.headline).foregroundStyle(t.suave).frame(minHeight: 48).contentShape(.rect) }
                .accessibilityIdentifier("colgado.volver")
        }
        .padding(24).frame(maxWidth: .infinity, alignment: .leading)
    }
}

import Nucleo
import SwiftUI

struct DiaVista: View {
    @Environment(Estado.self) private var estado
    @Environment(\.tono) private var t
    private var id: String { estado.nochePasada }
    private var n: Noche { estado.libro.noche(id) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                VStack(alignment: .leading, spacing: 14) {
                    Text(n.dormido == nil ? "¿Dónde ha dormido el móvil?" : "Anotado").font(.ancha(.title)).accessibilityAddTraits(.isHeader)
                    VStack(spacing: 8) {
                        opcion(.fuera, "Fuera del cuarto"); opcion(.cuarto, "En el cuarto"); opcion(.cama, "En la cama")
                    }
                }
                if !n.tareas.isEmpty {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Lo que apuntaste").font(.ancha(.title3)).accessibilityAddTraits(.isHeader)
                        VStack(spacing: 0) {
                            ForEach(n.tareas) { x in
                                Button { estado.cambiar { $0.cambiar(id) { n in if let i = n.tareas.firstIndex(where: { $0.id == x.id }) { n.tareas[i].hecha.toggle() } } } } label: {
                                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                                        Image(systemName: x.hecha ? "checkmark.square.fill" : "square").accessibilityHidden(true)
                                        Text(x.texto).strikethrough(x.hecha).foregroundStyle(x.hecha ? t.suave : t.tinta).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                                    }
                                    .padding(14).contentShape(.rect)
                                }
                                .buttonStyle(.plain).accessibilityAddTraits(x.hecha ? .isSelected : [])
                                if x.id != n.tareas.last?.id { t.fondo.frame(height: 1) }
                            }
                        }
                        .background(t.caja, in: .rect(cornerRadius: 8))
                    }
                }
                let b = estado.libro.balance(14)
                if b.contestadas > 0 { FilaVista(noches: estado.libro.noches.filter { $0.dormido != nil }.suffix(14).map { $0 }, b: b) }
            }
            .padding(24).frame(maxWidth: .infinity, alignment: .leading)
        }
        .sensoryFeedback(.selection, trigger: n.dormido)
    }

    private func opcion(_ d: Dormido, _ x: String) -> some View {
        let si = n.dormido == d
        return Button { estado.cambiar { $0.cambiar(id) { $0.dormido = d } } } label: {
            HStack { Text(x).font(.headline); Spacer(); if si { Image(systemName: "checkmark").fontWeight(.bold).accessibilityHidden(true) } }
                .padding(.horizontal, 16).frame(minHeight: 54)
                .background(si ? t.tinta : t.caja, in: .rect(cornerRadius: 8)).foregroundStyle(si ? t.fondo : t.tinta).contentShape(.rect)
        }
        .buttonStyle(.plain).accessibilityAddTraits(si ? .isSelected : []).accessibilityIdentifier("dia.\(d.rawValue)")
    }
}

/// Una percha por noche: llena si el móvil durmió fuera.
private struct FilaVista: View {
    @Environment(\.tono) private var t
    let noches: [Noche]
    let b: (contestadas: Int, fuera: Int)

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(b.contestadas == 1 ? (b.fuera == 1 ? "Una noche fuera" : "Ninguna noche fuera") : "\(b.fuera) de \(b.contestadas) noches fuera").font(.ancha(.title3)).accessibilityAddTraits(.isHeader).accessibilityIdentifier("dia.balance")
            HStack(alignment: .top, spacing: 6) {
                ForEach(noches) { n in
                    VStack(spacing: 0) {
                        t.tinta.frame(width: 2, height: 10)
                        RoundedRectangle(cornerRadius: 3).fill(n.dormido == .fuera ? t.tinta : .clear).strokeBorder(t.tinta, lineWidth: 2).frame(width: 15, height: 26)
                    }
                }
            }
            .padding(.top, 2).overlay(alignment: .top) { t.tinta.frame(height: 2) }
            .accessibilityHidden(true)
        }
    }
}

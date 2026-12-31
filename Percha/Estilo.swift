import SwiftUI

extension Color {
    init(_ h: UInt32) { self.init(red: Double(h >> 16 & 255) / 255, green: Double(h >> 8 & 255) / 255, blue: Double(h & 255) / 255) }
}

struct Tono {
    let fondo, tinta, suave, caja: Color
    /// Luz cálida y baja sobre ciruela.
    static let noche = Tono(fondo: Color(0x1C1424), tinta: Color(0xF0C987), suave: Color(0xB79A78), caja: Color(0x33263F))
    static let dia = Tono(fondo: Color(0xF6E7B2), tinta: Color(0x2B1B3A), suave: Color(0x5E4B66), caja: Color(0xFFF6D6))
}
extension EnvironmentValues { @Entry var tono = Tono.noche }

extension Font {
    /// San Francisco ancha.
    static func ancha(_ e: Font.TextStyle) -> Font { .system(e, weight: .bold).width(.expanded) }
}

struct BotonLleno: ButtonStyle {
    @Environment(\.tono) private var t
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline.width(.expanded)).multilineTextAlignment(.center).frame(maxWidth: .infinity, minHeight: 58).padding(.horizontal, 16)
            .background(t.tinta, in: .rect(cornerRadius: 8)).foregroundStyle(t.fondo).opacity(configuration.isPressed ? 0.75 : 1)
    }
}

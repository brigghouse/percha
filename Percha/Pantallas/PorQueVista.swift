import SwiftUI

struct PorQueVista: View {
    @Environment(\.dismiss) private var cerrar
    @Environment(Estado.self) private var estado
    var body: some View {
        let t = estado.deNoche ? Tono.noche : Tono.dia
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    Text("Por qué fuera del cuarto").font(.ancha(.title)).accessibilityAddTraits(.isHeader)
                    parte("La cama, para dormir", "En una encuesta a unos 45.000 estudiantes noruegos, cada hora de pantalla en la cama iba con 24 minutos menos de sueño y más síntomas de insomnio. Daba igual si eran redes u otra cosa. Es una relación: no demuestra qué causa qué.",
                          "Hjetland y otros, Frontiers in Psychiatry, 2025", "https://pmc.ncbi.nlm.nih.gov/articles/PMC12015757/")
                    parte("Dejarlo un rato antes", "En un ensayo pequeño, 19 personas dejaron el móvil media hora antes de acostarse durante cuatro semanas. Según lo que apuntaban ellas mismas, se dormían antes y dormían algo más. Otras 19, sin ninguna indicación, siguieron casi igual.",
                          "He y otros, PLOS ONE, 2020", "https://pmc.ncbi.nlm.nih.gov/articles/PMC7010281")
                    parte("Apuntar lo pendiente", "En un laboratorio del sueño, 57 jóvenes escribieron cinco minutos antes de dormir. Quienes apuntaron lo que les quedaba por hacer se durmieron unos nueve minutos antes que quienes escribieron lo que ya habían hecho.",
                          "Scullin y otros, Journal of Experimental Psychology: General, 2018", "https://pmc.ncbi.nlm.nih.gov/articles/PMC5758411")
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Lo que no se sabe").font(.ancha(.title3)).accessibilityAddTraits(.isHeader)
                        Text("Son sobre todo estudios con gente joven, y los dos experimentos son pequeños. En el del móvil, todos querían usarlo menos, y en el de la lista solo se midió una noche. Quien deja el móvil sabe que lo ha dejado, y eso también influye. Esta app no se ha probado en ningún estudio.")
                    }
                    Text("Perchero no trata el insomnio. Si duermes mal varias noches por semana desde hace tiempo, habla con tu médico.").font(.footnote).foregroundStyle(t.suave)
                }
                .padding(24).frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(t.fondo.ignoresSafeArea()).foregroundStyle(t.tinta)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Listo") { cerrar() } } }
        }
        .tint(t.tinta)
    }
    private func parte(_ a: String, _ x: String, _ fuente: String, _ url: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(a).font(.ancha(.title3)).accessibilityAddTraits(.isHeader)
            Text(x)
            if let u = URL(string: url) { Link(destination: u) { Text(fuente).underline().multilineTextAlignment(.leading) }.font(.footnote) }
        }
    }
}

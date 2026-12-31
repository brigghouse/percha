import AppIntents

struct ColgarMovil: AppIntent {
    static let title: LocalizedStringResource = "Colgar el móvil"
    static let description = IntentDescription("Abre Perchero para apuntar lo de mañana y dejar el móvil fuera del cuarto.")
    static let supportedModes: IntentModes = .foreground(.immediate)
    @MainActor
    func perform() async throws -> some IntentResult {
        Estado.compartido.ver(noche: true)
        return .result()
    }
}
struct AtajosDePercha: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: ColgarMovil(), phrases: ["Colgar el móvil en \(.applicationName)", "Abre \(.applicationName) para dormir"], shortTitle: "Colgar el móvil", systemImageName: "moon")
    }
}

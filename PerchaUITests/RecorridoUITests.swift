import XCTest

@MainActor
final class RecorridoUITests: XCTestCase {
    override func setUp() async throws { continueAfterFailure = false }
    private func lanzar(_ extra: String...) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-limpio", "-AppleLanguages", "(es)", "-AppleLocale", "es_ES"] + extra
        app.launch(); return app
    }
    private func foto(_ n: String) { let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = n; a.lifetime = .keepAlways; add(a) }
    private func que(_ app: XCUIApplication, _ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }
    private func toca(_ app: XCUIApplication, _ id: String) { let e = que(app, id); XCTAssertTrue(e.waitForExistence(timeout: 30), "No sale \(id)"); e.tap() }

    /// Se apunta de noche y se encuentra de día.
    func testNocheYDia() {
        let app = lanzar("-noche")
        let campo = app.textFields["noche.campo"]
        XCTAssertTrue(campo.waitForExistence(timeout: 30)); foto("noche vacia")
        campo.tap(); campo.typeText("Comprar pan\n"); campo.typeText("Llamar a Ana")
        toca(app, "noche.colgar")
        XCTAssertTrue(que(app, "colgado.frase").waitForExistence(timeout: 10)); sleep(1); foto("colgado")
        toca(app, "colgado.volver")
        XCTAssertTrue(app.staticTexts["Comprar pan"].waitForExistence(timeout: 5)); XCTAssertTrue(app.staticTexts["Llamar a Ana"].exists)
        toca(app, "raiz.alternar"); toca(app, "dia.fuera")
        XCTAssertTrue(que(app, "dia.balance").waitForExistence(timeout: 5)); foto("dia contestado")
    }
    func testPantallas() {
        let app = lanzar("-dia", "-ejemplo")
        XCTAssertTrue(que(app, "dia.balance").waitForExistence(timeout: 30)); foto("dia")
        toca(app, "raiz.porque"); sleep(1); foto("por que"); app.buttons["Listo"].tap()
        toca(app, "raiz.ajustes"); sleep(1); foto("ajustes")
        for _ in 0..<3 where !que(app, "ajustes.borrar").isHittable { app.swipeUp() }
        toca(app, "ajustes.borrar"); XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 5))
    }
    /// Toca el propio interruptor cuando ya está quieto, y otra vez si el toque se pierde.
    private func enciende(_ i: XCUIElement) {
        for _ in 0..<4 where i.value as? String != "1" { sleep(3); i.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap(); sleep(2) }
    }
    /// Sin permiso lo dice y no se olvida de lo que se pidió: al darlo en Ajustes del iPhone se arregla solo.
    func testAvisoDenegadoYLuegoConcedido() throws {
        let app = lanzar("-dia")
        toca(app, "raiz.ajustes")
        let i = app.switches["Avisarme media hora antes"].firstMatch; XCTAssertTrue(i.waitForExistence(timeout: 10))
        enciende(i)
        let pregunta = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch
        XCTAssertTrue(pregunta.waitForExistence(timeout: 30), "No pide permiso"); pregunta.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.alerts.buttons["Ahora no"].waitForExistence(timeout: 20)); app.alerts.buttons["Ahora no"].tap()
        let permiso = que(app, "ajustes.permiso"); XCTAssertTrue(permiso.waitForExistence(timeout: 10)); foto("sin permiso")
        permiso.tap()
        let ajustes = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        let s = ajustes.switches.firstMatch, hay = s.waitForExistence(timeout: 60); foto("ajustes del iPhone")
        // Lo que sigue depende de la app Ajustes de Apple: si no enseña el interruptor, queda dicho y no se da por probado.
        try XCTSkipUnless(hay, "Ajustes del iPhone no enseña el interruptor")
        enciende(s); foto("permiso dado")
        app.activate()
        XCTAssertTrue(permiso.waitForNonExistence(timeout: 30), "Con el permiso dado sigue diciendo que falta"); foto("con permiso")
    }
    func testLetraEnorme() {
        let app = lanzar("-noche", "-ejemplo", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL")
        XCTAssertTrue(que(app, "noche.colgar").waitForExistence(timeout: 30)); foto("grande noche")
        toca(app, "raiz.alternar"); sleep(1); foto("grande dia")
    }
    /// Las capturas de la ficha. Solo las hace el flujo `capturas`.
    func testTienda() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["CAPTURAS_TIENDA"] == "1")
        let app = lanzar("-noche", "-ejemplo")
        XCTAssertTrue(que(app, "noche.colgar").waitForExistence(timeout: 60)); foto("tienda-1-noche")
        toca(app, "noche.colgar"); XCTAssertTrue(que(app, "colgado.frase").waitForExistence(timeout: 10)); sleep(1); foto("tienda-2-colgado")
        app.terminate()
        let d = lanzar("-dia", "-ejemplo")
        XCTAssertTrue(que(d, "dia.balance").waitForExistence(timeout: 60)); toca(d, "dia.fuera"); sleep(1); foto("tienda-3-dia")
        toca(d, "raiz.porque"); sleep(1); foto("tienda-4-porque")
    }
}

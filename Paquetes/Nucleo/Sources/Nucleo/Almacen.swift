import Foundation

/// Guarda el libro en un fichero de la app, entero y de una vez.
public struct Almacen: Sendable {
    public let carpeta: URL
    public init(carpeta: URL) { self.carpeta = carpeta }
    private var fichero: URL { carpeta.appendingPathComponent("libro.json") }

    public func leer() -> Libro {
        guard FileManager.default.fileExists(atPath: fichero.path) else { return Libro() }
        if let d = try? Data(contentsOf: fichero), let r = try? JSONDecoder().decode(Libro.self, from: d) { return r }
        // Ilegible: se aparta en vez de pisarlo, por si se puede recuperar.
        let copia = carpeta.appendingPathComponent("libro-ilegible.json")
        try? FileManager.default.removeItem(at: copia)
        try? FileManager.default.moveItem(at: fichero, to: copia)
        return Libro()
    }
    public func guardar(_ r: Libro) throws {
        try FileManager.default.createDirectory(at: carpeta, withIntermediateDirectories: true)
        try JSONEncoder().encode(r).write(to: fichero, options: .atomic)
    }
    public func borrar() throws {
        if FileManager.default.fileExists(atPath: carpeta.path) { try FileManager.default.removeItem(at: carpeta) }
    }
}

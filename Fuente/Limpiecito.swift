import SwiftUI
import AppKit
import CryptoKit

// Limpiecito · limpiador gratuito para Mac · Punto Papaya
// Nota: sin @State (en SDK nuevos es un macro que solo trae Xcode). El estado vive en ObservableObject.

let appVersion = (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "2.0"
let collaborateURL = URL(string: "https://link.mercadopago.cl/puntopapaya")!
let websiteURL = URL(string: "https://www.puntopapaya.com")!
let ownBundleID = "com.puntopapaya.limpiecito"


// MARK: - Utilidades

extension Color {
    static let papaya = Color(red: 0.97, green: 0.45, blue: 0.27)
}

func fmt(_ bytes: Int64) -> String {
    ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
}

// MARK: - Marca

/// El punto papaya
struct PapayaDot: View {
    var size: CGFloat = 14
    var body: some View {
        Circle()
            .fill(LinearGradient(colors: [Color(red: 1.0, green: 0.56, blue: 0.36), Color.papaya],
                                 startPoint: .topLeading, endPoint: .bottomTrailing))
            .frame(width: size, height: size)
    }
}

/// "Limpiecito" en Spot Italic. El logotipo se genera como imagen al compilar (Resources/logotipo.png),
/// así la fuente no viaja dentro de la app. Si no está, usa una itálica del sistema.
struct Wordmark: View {
    var height: CGFloat = 24
    static let image: NSImage? = Bundle.main.image(forResource: "logotipo")

    var body: some View {
        if let img = Wordmark.image {
            Image(nsImage: img)
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(height: height)
                .accessibilityLabel("Limpiecito")
        } else {
            Text("Limpiecito")
                .font(.system(size: height * 0.9, weight: .heavy).italic())
        }
    }
}

struct BrandLockup: View {
    var height: CGFloat = 24
    var body: some View {
        HStack(alignment: .center, spacing: height * 0.35) {
            PapayaDot(size: height * 0.62)
            Wordmark(height: height)
        }
    }
}

struct CollaborateButton: View {
    var prominent = false
    var body: some View {
        Button {
            NSWorkspace.shared.open(collaborateURL)
        } label: {
            Label("Colaborar", systemImage: "heart.fill")
                .frame(maxWidth: prominent ? nil : CGFloat.infinity)
        }
        .help("Limpiecito es gratis. Si te sirve, puedes apoyar a Punto Papaya.")
    }
}

// MARK: - Modelo

struct Item: Identifiable, Hashable, Sendable {
    let url: URL
    var name: String
    var size: Int64
    var detail: String = ""
    var selected: Bool = true
    var contentsOnly: Bool = false   // borrar lo de adentro y dejar la carpeta
    var isOriginal: Bool = false     // en duplicados, la copia que se conserva
    var id: URL { url }
}

enum Category: String, CaseIterable, Identifiable, Sendable {
    case resumen, cache, logs, edicion, papelera, duplicados, grandes, descargas, apps, inicio, actualizar
    var id: Self { self }

    var title: String {
        switch self {
        case .resumen: "Resumen"
        case .cache: "Cachés"
        case .logs: "Registros"
        case .edicion: "Cachés de edición"
        case .papelera: "Papelera"
        case .duplicados: "Duplicados"
        case .grandes: "Archivos grandes"
        case .descargas: "Descargas antiguas"
        case .apps: "Desinstalador"
        case .inicio: "Inicio de sesión"
        case .actualizar: "Actualizar"
        }
    }

    var icon: String {
        switch self {
        case .resumen: "sparkles"
        case .cache: "archivebox"
        case .logs: "doc.text"
        case .edicion: "film.stack"
        case .papelera: "trash"
        case .duplicados: "doc.on.doc"
        case .grandes: "externaldrive"
        case .descargas: "arrow.down.circle"
        case .apps: "square.grid.2x2"
        case .inicio: "power"
        case .actualizar: "arrow.triangle.2.circlepath"
        }
    }

    var blurb: String {
        switch self {
        case .resumen: "Escaneo rápido de lo que se puede borrar sin riesgo."
        case .cache: "Archivos temporales que las apps vuelven a crear solas."
        case .logs: "Registros de actividad de apps y del sistema."
        case .edicion: "Media Cache de Premiere, Disk Cache de After Effects y CacheClip de DaVinci. Se regeneran, pero tendrás que volver a renderizar previsualizaciones."
        case .papelera: "Lo que ya borraste. Vaciarla es definitivo."
        case .duplicados: "Archivos de más de 20 MB repetidos en tu carpeta personal. Se conserva el más antiguo."
        case .grandes: "Archivos de más de 500 MB en tu carpeta personal. Revísalos uno por uno."
        case .descargas: "Cosas en Descargas que no tocas hace más de 90 días."
        case .apps: "Borra apps junto con los restos que dejan en la Biblioteca."
        case .inicio: "Procesos que se abren solos al iniciar sesión."
        case .actualizar: "Busca versiones nuevas de Limpiecito e instálalas."
        }
    }

    /// Lo que entra en "Limpiar todo"
    static let safe: [Category] = [.cache, .logs, .edicion, .papelera]
}

// MARK: - Escáner

enum Scanner {
    static var fm: FileManager { FileManager.default }
    static var home: URL { FileManager.default.homeDirectoryForCurrentUser }
    static var library: URL { home.appendingPathComponent("Library") }

    static let sizeKeys: [URLResourceKey] = [.totalFileAllocatedSizeKey, .fileAllocatedSizeKey, .isRegularFileKey]

    static func size(of url: URL) -> Int64 {
        var isDir: ObjCBool = false
        guard fm.fileExists(atPath: url.path, isDirectory: &isDir) else { return 0 }
        if !isDir.boolValue {
            let v = try? url.resourceValues(forKeys: Set(sizeKeys))
            return Int64(v?.totalFileAllocatedSize ?? v?.fileAllocatedSize ?? 0)
        }
        var total: Int64 = 0
        if let e = fm.enumerator(at: url, includingPropertiesForKeys: sizeKeys, options: [], errorHandler: { _, _ in true }) {
            for case let f as URL in e {
                if let v = try? f.resourceValues(forKeys: Set(sizeKeys)), v.isRegularFile == true {
                    total += Int64(v.totalFileAllocatedSize ?? v.fileAllocatedSize ?? 0)
                }
            }
        }
        return total
    }

    static func children(of dir: URL, selected: Bool = true, detail: String = "") throws -> [Item] {
        let urls = try fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil, options: [])
        return urls
            .filter { $0.lastPathComponent != ".DS_Store" && $0.lastPathComponent != ".localized" }
            .map { Item(url: $0, name: $0.lastPathComponent, size: size(of: $0), detail: detail, selected: selected) }
            .filter { $0.size > 0 }
            .sorted { $0.size > $1.size }
    }

    // Cachés de Premiere, After Effects y DaVinci
    static func editingCaches() -> [Item] {
        let adobe = library.appendingPathComponent("Application Support/Adobe/Common")
        let fixed: [(URL, String, String)] = [
            (adobe.appendingPathComponent("Media Cache Files"), "Media Cache Files", "Premiere / After Effects"),
            (adobe.appendingPathComponent("Media Cache"), "Media Cache (base de datos)", "Premiere / After Effects"),
            (adobe.appendingPathComponent("Peak Files"), "Peak Files", "Premiere: formas de onda"),
            (library.appendingPathComponent("Caches/Adobe/After Effects"), "Disk Cache", "After Effects"),
            (home.appendingPathComponent("Movies/CacheClip"), "CacheClip", "DaVinci Resolve"),
        ]
        var out: [Item] = []
        for (url, name, detail) in fixed {
            let s = size(of: url)
            if s > 0 { out.append(Item(url: url, name: name, size: s, detail: detail, contentsOnly: true)) }
        }
        // CacheClip de DaVinci en discos externos (hasta 4 niveles de profundidad)
        let volumes = (try? fm.contentsOfDirectory(at: URL(fileURLWithPath: "/Volumes"), includingPropertiesForKeys: nil)) ?? []
        for vol in volumes where vol.resolvingSymlinksInPath().path != "/" {
            guard let e = fm.enumerator(at: vol, includingPropertiesForKeys: [.isDirectoryKey],
                                        options: [.skipsHiddenFiles, .skipsPackageDescendants],
                                        errorHandler: { _, _ in true }) else { continue }
            for case let f as URL in e {
                if e.level > 4 { e.skipDescendants(); continue }
                guard (try? f.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true else { continue }
                if f.lastPathComponent == "CacheClip" {
                    e.skipDescendants()
                    let s = size(of: f)
                    if s > 0 {
                        let where_ = f.deletingLastPathComponent().path
                        out.append(Item(url: f, name: "CacheClip", size: s,
                                        detail: "DaVinci Resolve · " + where_, contentsOnly: true))
                    }
                }
            }
        }
        return out.sorted { $0.size > $1.size }
    }

    static func largeFiles(minBytes: Int64 = 500_000_000) -> [Item] {
        filesInHome(minBytes: minBytes).map {
            let folder = $0.deletingLastPathComponent().path.replacingOccurrences(of: home.path, with: "~")
            return Item(url: $0, name: $0.lastPathComponent, size: size(of: $0), detail: folder, selected: false)
        }
        .sorted { $0.size > $1.size }
    }

    static func filesInHome(minBytes: Int64) -> [URL] {
        let keys: [URLResourceKey] = [.isRegularFileKey, .totalFileAllocatedSizeKey, .fileAllocatedSizeKey]
        let skip: Set<String> = ["Library", ".Trash"]
        var out: [URL] = []
        guard let e = fm.enumerator(at: home, includingPropertiesForKeys: keys,
                                    options: [.skipsHiddenFiles, .skipsPackageDescendants],
                                    errorHandler: { _, _ in true }) else { return [] }
        for case let f as URL in e {
            if e.level == 1 && skip.contains(f.lastPathComponent) { e.skipDescendants(); continue }
            guard let v = try? f.resourceValues(forKeys: Set(keys)), v.isRegularFile == true else { continue }
            if Int64(v.totalFileAllocatedSize ?? v.fileAllocatedSize ?? 0) >= minBytes { out.append(f) }
        }
        return out
    }

    static func fileHash(_ url: URL) -> String? {
        guard let h = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? h.close() }
        var hasher = SHA256()
        while true {
            let chunk = autoreleasepool { h.readData(ofLength: 8 * 1024 * 1024) }
            if chunk.isEmpty { break }
            hasher.update(data: chunk)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    static func duplicates(minBytes: Int64 = 20_000_000) -> [Item] {
        let files = filesInHome(minBytes: minBytes)
        var bySize: [Int64: [URL]] = [:]
        for f in files {
            let s = Int64((try? f.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0)
            if s > 0 { bySize[s, default: []].append(f) }
        }
        var groups: [[URL]] = []
        for (_, list) in bySize where list.count > 1 {
            var byHash: [String: [URL]] = [:]
            for f in list { if let h = fileHash(f) { byHash[h, default: []].append(f) } }
            for (_, same) in byHash where same.count > 1 { groups.append(same) }
        }
        func created(_ u: URL) -> Date {
            (try? u.resourceValues(forKeys: [.creationDateKey]))?.creationDate ?? .distantFuture
        }
        var out: [Item] = []
        let sorted = groups.sorted { (size(of: $0[0]) * Int64($0.count - 1)) > (size(of: $1[0]) * Int64($1.count - 1)) }
        for group in sorted {
            let ordered = group.sorted { created($0) < created($1) }
            let original = ordered[0]
            let folder: (URL) -> String = { $0.deletingLastPathComponent().path.replacingOccurrences(of: home.path, with: "~") }
            out.append(Item(url: original, name: original.lastPathComponent, size: size(of: original),
                            detail: "Original (se conserva) · " + folder(original), selected: false, isOriginal: true))
            for copy in ordered.dropFirst() {
                out.append(Item(url: copy, name: copy.lastPathComponent, size: size(of: copy),
                                detail: "Copia · " + folder(copy), selected: true))
            }
        }
        return out
    }

    static func oldDownloads(days: Int = 90) -> [Item] {
        let dir = home.appendingPathComponent("Downloads")
        let limit = Date().addingTimeInterval(-Double(days) * 86_400)
        guard let urls = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.contentModificationDateKey],
                                                     options: [.skipsHiddenFiles]) else { return [] }
        let df = DateFormatter()
        df.dateStyle = .medium
        df.locale = Locale(identifier: "es_CL")
        return urls.compactMap { u -> Item? in
            let v = try? u.resourceValues(forKeys: [.contentModificationDateKey])
            guard let d = v?.contentModificationDate, d < limit else { return nil }
            return Item(url: u, name: u.lastPathComponent, size: size(of: u),
                        detail: "Modificado el " + df.string(from: d), selected: false)
        }
        .sorted { $0.size > $1.size }
    }

    static func apps() -> [Item] {
        let dirs = [URL(fileURLWithPath: "/Applications"), home.appendingPathComponent("Applications")]
        var out: [Item] = []
        for d in dirs {
            guard let urls = try? fm.contentsOfDirectory(at: d, includingPropertiesForKeys: nil) else { continue }
            for u in urls where u.pathExtension == "app" {
                let bid = Bundle(url: u)?.bundleIdentifier ?? ""
                if bid.hasPrefix("com.apple.") || bid == ownBundleID || bid == "com.puntopapaya.despeje" { continue }
                out.append(Item(url: u, name: u.deletingPathExtension().lastPathComponent,
                                size: size(of: u), detail: bid, selected: false))
            }
        }
        return out.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    static func leftovers(for app: Item) -> [Item] {
        let folders = ["Application Support", "Caches", "Preferences", "Containers", "Group Containers",
                       "Logs", "Saved Application State", "HTTPStorages", "WebKit", "Cookies", "LaunchAgents"]
        let bid = app.detail.lowercased()
        let name = app.name.lowercased()
        var out: [Item] = []
        for folder in folders {
            let dir = library.appendingPathComponent(folder)
            guard let urls = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else { continue }
            for u in urls {
                let n = u.lastPathComponent.lowercased()
                if (!bid.isEmpty && n.contains(bid)) || n == name {
                    out.append(Item(url: u, name: u.lastPathComponent, size: size(of: u), detail: folder))
                }
            }
        }
        return out.sorted { $0.size > $1.size }
    }

    static func scan(_ c: Category) throws -> [Item] {
        switch c {
        case .cache: return try children(of: library.appendingPathComponent("Caches"))
        case .logs: return try children(of: library.appendingPathComponent("Logs"))
        case .edicion: return editingCaches()
        case .papelera:
            let trash = home.appendingPathComponent(".Trash")
            if let list = try? children(of: trash) {
                let t = trashSize()
                if !list.isEmpty { return list }
                return t > 0 ? [Item(url: trash, name: "Papelera", size: t,
                                     detail: "Todo el contenido de la papelera", contentsOnly: true)] : []
            }
            // Sin Acceso total al disco no se puede leer la papelera: se muestra igual para poder vaciarla con el Finder
            return [Item(url: trash, name: "Papelera", size: 0,
                         detail: "No puedo ver el tamaño sin Acceso total al disco, pero sí puedo vaciarla",
                         contentsOnly: true)]
        case .duplicados: return duplicates()
        case .grandes: return largeFiles()
        case .descargas: return oldDownloads()
        case .apps: return apps()
        case .inicio:
            return (try? children(of: library.appendingPathComponent("LaunchAgents"),
                                  selected: false, detail: "Se abre al iniciar sesión")) ?? []
        case .resumen, .actualizar: return []
        }
    }

    /// Mueve a la papelera (o borra definitivo). Devuelve cuántos bytes se liberaron y cuántos fallaron.
    static func remove(_ items: [Item], permanently: Bool) -> (freed: Int64, failed: [String]) {
        var freed: Int64 = 0
        var failed: [String] = []
        func drop(_ u: URL) -> Bool {
            do {
                if permanently { try fm.removeItem(at: u) } else { try fm.trashItem(at: u, resultingItemURL: nil) }
                return true
            } catch { return false }
        }
        for item in items {
            if item.contentsOnly {
                let kids = (try? fm.contentsOfDirectory(at: item.url, includingPropertiesForKeys: nil)) ?? []
                var ok = true
                for k in kids where !drop(k) { ok = false }
                if ok { freed += item.size } else { failed.append(item.name) }
            } else if drop(item.url) {
                freed += item.size
            } else {
                failed.append(item.name)
            }
        }
        return (freed, failed)
    }

    /// Vacía la papelera completa usando el Finder. Devuelve nil si salió bien, o el error.
    static func emptyTrashWithFinder() -> String? {
        var err: NSDictionary?
        let script = NSAppleScript(source: "tell application \"Finder\" to empty trash")
        _ = script?.executeAndReturnError(&err)
        if let err {
            let n = err[NSAppleScript.errorNumber] as? Int ?? 0
            if n == -1743 {
                return "macOS no dejó que Limpiecito controle el Finder. Ve a Ajustes del Sistema > Privacidad y seguridad > Automatización, activa Finder bajo Limpiecito y vuelve a intentar."
            }
            return (err[NSAppleScript.errorMessage] as? String) ?? "Error \(n)"
        }
        return nil
    }

    static func trashSize() -> Int64 {
        var total = size(of: home.appendingPathComponent(".Trash"))
        let uid = getuid()
        let vols = (try? fm.contentsOfDirectory(at: URL(fileURLWithPath: "/Volumes"), includingPropertiesForKeys: nil)) ?? []
        for v in vols { total += size(of: v.appendingPathComponent(".Trashes/\(uid)")) }
        return total
    }

    /// true si la app tiene Acceso total al disco (puede listar la papelera)
    static func hasFullDiskAccess() -> Bool {
        (try? fm.contentsOfDirectory(atPath: home.appendingPathComponent(".Trash").path)) != nil
    }

    static func openFullDiskAccessSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
            NSWorkspace.shared.open(url)
        }
    }

    static func freeSpace() -> Int64? {
        let v = try? URL(fileURLWithPath: "/").resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
        return v?.volumeAvailableCapacityForImportantUsage
    }
}

// MARK: - Actualizador

enum Updater {
    static func run(_ path: String, _ args: [String], cwd: URL? = nil) -> (Int32, String) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: path)
        p.arguments = args
        if let cwd { p.currentDirectoryURL = cwd }
        let pipe = Pipe()
        p.standardOutput = pipe
        p.standardError = pipe
        do { try p.run() } catch { return (-1, error.localizedDescription) }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        return (p.terminationStatus, String(decoding: data, as: UTF8.self))
    }

    /// Abre un diálogo para elegir el .dmg (o .zip / carpeta del código). Corre en el hilo principal.
    @MainActor
    static func pickSource() -> URL? {
        let panel = NSOpenPanel()
        panel.title = "Elige el Limpiecito.dmg nuevo"
        panel.prompt = "Actualizar"
        panel.canChooseFiles = true
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.directoryURL = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
        NSApp.activate(ignoringOtherApps: true)
        return panel.runModal() == .OK ? panel.url : nil
    }

    static func isValidApp(_ url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.appendingPathComponent("Contents/MacOS/Limpiecito").path)
    }

    /// Busca Limpiecito.app dentro de una carpeta
    static func findApp(in root: URL) -> URL? {
        guard let e = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil,
                                                     options: [], errorHandler: { _, _ in true }) else { return nil }
        for case let f as URL in e {
            if f.pathExtension == "app" {
                e.skipDescendants()
                if f.lastPathComponent == "Limpiecito.app" && isValidApp(f) { return f }
            }
            if f.path.contains("__MACOSX") { e.skipDescendants() }
        }
        return nil
    }

    /// Prepara la app nueva: desde un .dmg, un .zip, una .app o la carpeta del código (compilando).
    static func build(from source: URL) -> Result<URL, String> {
        let fm = FileManager.default
        let work = fm.temporaryDirectory.appendingPathComponent("limpiecito-" + UUID().uuidString)
        do { try fm.createDirectory(at: work, withIntermediateDirectories: true) }
        catch { return .failure("No pude crear la carpeta temporal: \(error.localizedDescription)") }
        let ext = source.pathExtension.lowercased()
        let dest = work.appendingPathComponent("Limpiecito.app")

        if ext == "dmg" {
            let mnt = work.appendingPathComponent("montaje")
            try? fm.createDirectory(at: mnt, withIntermediateDirectories: true)
            let (st, out) = run("/usr/bin/hdiutil", ["attach", "-nobrowse", "-readonly", "-noverify",
                                                     "-mountpoint", mnt.path, source.path])
            guard st == 0 else { return .failure("No pude abrir el .dmg:\n" + out) }
            defer { _ = run("/usr/bin/hdiutil", ["detach", mnt.path, "-force"]) }
            guard let app = findApp(in: mnt) else { return .failure("Ese .dmg no trae Limpiecito.app.") }
            let (s2, o2) = run("/usr/bin/ditto", [app.path, dest.path])
            guard s2 == 0, isValidApp(dest) else { return .failure("No pude copiar la app del .dmg:\n" + o2) }
            return .success(dest)
        }

        if ext == "app" {
            guard isValidApp(source) else { return .failure("Esa app no es Limpiecito.") }
            let (s2, o2) = run("/usr/bin/ditto", [source.path, dest.path])
            guard s2 == 0 else { return .failure("No pude copiar la app:\n" + o2) }
            return .success(dest)
        }

        if ext == "zip" {
            let (st, out) = run("/usr/bin/ditto", ["-x", "-k", source.path, work.path])
            guard st == 0 else { return .failure("No pude descomprimir el zip:\n" + out) }
        } else {
            let (st, out) = run("/usr/bin/ditto", [source.path, work.appendingPathComponent("codigo").path])
            guard st == 0 else { return .failure("No pude copiar la carpeta:\n" + out) }
        }

        if let app = findApp(in: work) { return .success(app) }

        var script: URL?
        if let e = fm.enumerator(at: work, includingPropertiesForKeys: nil) {
            for case let f as URL in e where f.lastPathComponent == "construir.command" && !f.path.contains("__MACOSX") {
                script = f; break
            }
        }
        guard let script else {
            return .failure("No encontré Limpiecito.app ni el código para compilarla. Elige el Limpiecito.dmg que descargaste.")
        }
        let folder = script.deletingLastPathComponent()
        let (status, out) = run("/bin/bash", [script.path, "--sin-abrir"], cwd: folder)
        let app = folder.appendingPathComponent("Limpiecito.app")
        guard status == 0, isValidApp(app) else {
            return .failure("La compilación falló:\n" + String(out.suffix(2000)))
        }
        return .success(app)
    }

    /// Reemplaza la app instalada y la vuelve a abrir
    @discardableResult
    static func installAndRelaunch(_ newApp: URL) -> Bool {
        let dest = Bundle.main.bundleURL.path
        let pid = String(ProcessInfo.processInfo.processIdentifier)
        // Espera a que Limpiecito se cierre, reemplaza la app y la vuelve a abrir
        let cmd = "while /bin/kill -0 \"$3\" 2>/dev/null; do /bin/sleep 0.3; done; "
            + "/bin/rm -rf \"$1\" && /usr/bin/ditto \"$2\" \"$1\" && "
            + "/usr/bin/xattr -dr com.apple.quarantine \"$1\" 2>/dev/null; /usr/bin/open \"$1\""
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/nohup")
        p.arguments = ["/bin/bash", "-c", cmd, "limpiecito", dest, newApp.path, pid]
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        do {
            try p.run()
        } catch {
            return false
        }
        NSApp.terminate(nil)
        return true
    }
}

// MARK: - Actualización por internet (GitHub Releases)

struct GHAsset: Decodable, Sendable {
    let name: String
    let browser_download_url: String
}

struct GHRelease: Decodable, Sendable {
    let tag_name: String
    let html_url: String
    let assets: [GHAsset]

    var dmg: GHAsset? {
        assets.first(where: { $0.name == "Limpiecito.dmg" })
            ?? assets.first(where: { $0.name.lowercased().hasSuffix(".dmg") })
    }
}

enum OnlineUpdate {
    /// "usuario/repositorio" en GitHub. Se escribe en el Info.plist al construir (variable REPO de construir.command).
    static var repo: String {
        ((Bundle.main.infoDictionary?["LimpiecitoRepo"] as? String) ?? "").trimmingCharacters(in: .whitespaces)
    }

    static func numbers(_ v: String) -> [Int] {
        v.trimmingCharacters(in: CharacterSet(charactersIn: "vV "))
            .split(separator: ".")
            .map { Int($0.filter(\.isNumber)) ?? 0 }
    }

    static func isNewer(_ a: String, than b: String) -> Bool {
        let x = numbers(a), y = numbers(b)
        for i in 0..<max(x.count, y.count) {
            let p = i < x.count ? x[i] : 0
            let q = i < y.count ? y[i] : 0
            if p != q { return p > q }
        }
        return false
    }

    static func latest() async throws -> GHRelease? {
        guard repo.contains("/"),
              let url = URL(string: "https://api.github.com/repos/\(repo)/releases/latest") else { return nil }
        var req = URLRequest(url: url)
        req.timeoutInterval = 15
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        req.setValue("Limpiecito/\(appVersion)", forHTTPHeaderField: "User-Agent")
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return try JSONDecoder().decode(GHRelease.self, from: data)
    }

    static func download(_ asset: GHAsset) async throws -> URL {
        guard let url = URL(string: asset.browser_download_url) else { throw "El enlace de descarga no es válido." }
        let (tmp, resp) = try await URLSession.shared.download(from: url)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else { throw "GitHub no entregó el archivo." }
        let dest = FileManager.default.temporaryDirectory
            .appendingPathComponent("Limpiecito-" + UUID().uuidString + ".dmg")
        try FileManager.default.moveItem(at: tmp, to: dest)
        return dest
    }
}

// MARK: - Estado

@MainActor
final class Store: ObservableObject {
    @Published var items: [Category: [Item]] = [:]
    @Published var scanning: Set<Category> = []
    @Published var leftovers: [URL: [Item]] = [:]
    @Published var message: String?
    @Published var freeText = ""
    @Published var cleaningAll = false
    @Published var updateStatus = ""
    @Published var updating = false

    private var timer: Timer?

    init() {
        refreshFree()
        Task { await self.checkOnline(manual: false) }
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refreshFree() }
        }
    }

    func refreshFree() {
        freeText = Scanner.freeSpace().map { fmt($0) + " libres" } ?? ""
    }

    func total(_ c: Category) -> Int64? {
        items[c].map { $0.filter { !$0.isOriginal }.reduce(0) { $0 + $1.size } }
    }

    var safeTotal: Int64 {
        Category.safe.reduce(0) { $0 + (total($1) ?? 0) }
    }

    func editorsRunning() -> [String] {
        let ids = ["com.blackmagic-design.DaVinciResolve": "DaVinci Resolve",
                   "com.adobe.PremierePro": "Premiere Pro",
                   "com.adobe.AfterEffects": "After Effects"]
        var names = Set<String>()
        for app in NSWorkspace.shared.runningApplications {
            guard let bid = app.bundleIdentifier else { continue }
            for (prefix, name) in ids where bid.hasPrefix(prefix) { names.insert(name) }
        }
        return names.sorted()
    }

    func scan(_ c: Category) async {
        if c == .resumen { await scanAll(); return }
        scanning.insert(c)
        let result = await Task.detached(priority: .userInitiated) { () -> Result<[Item], Error> in
            do { return .success(try Scanner.scan(c)) } catch { return .failure(error) }
        }.value
        scanning.remove(c)
        switch result {
        case .success(let list):
            items[c] = list
        case .failure:
            items[c] = []
            message = "No pude leer \(c.title). Dale Acceso total al disco a Limpiecito en Ajustes del Sistema > Privacidad y seguridad, y vuelve a abrir la app."
        }
    }

    func scanAll() async {
        scanning.insert(.resumen)
        for c in [Category.cache, .logs, .edicion, .papelera, .descargas, .inicio] { await scan(c) }
        scanning.remove(.resumen)
    }

    func toggle(_ c: Category, _ id: URL) {
        guard var list = items[c], let i = list.firstIndex(where: { $0.id == id }) else { return }
        list[i].selected.toggle()
        items[c] = list
    }

    func setAll(_ c: Category, _ value: Bool) {
        guard var list = items[c] else { return }
        for i in list.indices where !list[i].isOriginal { list[i].selected = value }
        items[c] = list
    }

    /// Borra lo marcado de una categoría. Devuelve bytes liberados y nombres que fallaron.
    private func removeSelected(_ c: Category) async -> (Int64, [String]) {
        let sel = (items[c] ?? []).filter(\.selected)
        guard !sel.isEmpty else { return (0, []) }
        if c == .edicion {
            let open = editorsRunning()
            if !open.isEmpty {
                return (0, ["cachés de edición (cierra " + open.joined(separator: ", ") + ")"])
            }
        }
        let permanent = (c == .papelera)
        let all = (items[c] ?? []).allSatisfy(\.selected)
        if permanent && all {
            let before = (items[c] ?? []).reduce(0) { $0 + $1.size }
            let err = Scanner.emptyTrashWithFinder()   // NSAppleScript tiene que correr en el hilo principal
            await scan(c)
            if let err { return (0, ["papelera: " + err]) }
            return (before, [])
        }
        let r = await Task.detached { Scanner.remove(sel, permanently: permanent) }.value
        await scan(c)
        return (r.freed, r.failed)
    }

    func clean(_ c: Category) async {
        let (freed, failed) = await removeSelected(c)
        refreshFree()
        if let t = failed.first(where: { $0.hasPrefix("papelera: ") }) {
            message = String(t.dropFirst("papelera: ".count))
        } else if !failed.isEmpty {
            message = "Liberaste \(fmt(freed)). No pude mover \(failed.count) elemento(s), probablemente porque están en uso: "
                + failed.prefix(4).joined(separator: ", ")
        }
    }

    /// Limpiar todo: cachés, registros, cachés de edición y (opcional) papelera
    func cleanAll(includeTrash: Bool) async {
        cleaningAll = true
        let cats = includeTrash ? Category.safe : Category.safe.filter { $0 != .papelera }
        for c in cats where items[c] == nil { await scan(c) }
        var freed: Int64 = 0
        var failed: [String] = []
        for c in cats {
            let r = await removeSelected(c)
            freed += r.0
            failed += r.1
        }
        cleaningAll = false
        refreshFree()
        var text = "Listo. Liberaste \(fmt(freed))."
        if !failed.isEmpty {
            text += " Quedaron \(failed.count) elemento(s) sin mover porque estaban en uso"
            if let t = failed.first(where: { $0.hasPrefix("papelera: ") }) {
                text += ". La papelera no se vació: " + String(t.dropFirst("papelera: ".count))
            }
            if let editors = failed.first(where: { $0.hasPrefix("cachés de edición") }) {
                text += "; además se saltaron las " + editors
            }
            text += "."
        }
        message = text
    }

    func loadLeftovers(_ app: Item) async {
        let found = await Task.detached { Scanner.leftovers(for: app) }.value
        leftovers[app.id] = found
    }

    func toggleLeftover(_ app: URL, _ id: URL) {
        guard var list = leftovers[app], let i = list.firstIndex(where: { $0.id == id }) else { return }
        list[i].selected.toggle()
        leftovers[app] = list
    }

    func uninstall(_ app: Item) async {
        let list = [app] + (leftovers[app.id] ?? []).filter(\.selected)
        let r = await Task.detached { Scanner.remove(list, permanently: false) }.value
        if !r.failed.isEmpty {
            message = "No pude mover: " + r.failed.prefix(4).joined(separator: ", ")
                + ". Si la app está abierta, ciérrala y vuelve a intentar."
        }
        leftovers[app.id] = nil
        refreshFree()
        await scan(.apps)
    }

    func checkUpdate() async {
        guard let source = Updater.pickSource() else { return }
        updating = true
        updateStatus = "Preparando \(source.lastPathComponent)…"
        let result = await Task.detached { Updater.build(from: source) }.value
        switch result {
        case .success(let app):
            updateStatus = "Listo. Reiniciando Limpiecito…"
            if !Updater.installAndRelaunch(app) {
                updating = false
                updateStatus = "Compiló bien, pero no pude reemplazar la app. La versión nueva quedó en:\n" + app.path
            }
        case .failure(let err):
            updating = false
            updateStatus = err
        }
    }

    // Actualización por internet
    @Published var newRelease: GHRelease?
    @Published var checkingOnline = false

    func checkOnline(manual: Bool) async {
        checkingOnline = true
        defer { checkingOnline = false }
        if OnlineUpdate.repo.isEmpty {
            if manual { updateStatus = "Esta copia no sabe dónde buscar actualizaciones. Usa Elegir archivo." }
            return
        }
        do {
            if let r = try await OnlineUpdate.latest(),
               OnlineUpdate.isNewer(r.tag_name, than: appVersion), r.dmg != nil {
                newRelease = r
                if manual { updateStatus = "Hay una versión nueva: \(r.tag_name)." }
            } else if manual {
                updateStatus = "Tienes la última versión (\(appVersion))."
            }
        } catch {
            if manual { updateStatus = "No pude revisar si hay versiones nuevas. Revisa tu conexión a internet." }
        }
    }

    func installOnline() async {
        guard let r = newRelease, let asset = r.dmg else { return }
        updating = true
        updateStatus = "Descargando Limpiecito \(r.tag_name)…"
        do {
            let file = try await OnlineUpdate.download(asset)
            updateStatus = "Instalando Limpiecito \(r.tag_name)…"
            let result = await Task.detached { Updater.build(from: file) }.value
            switch result {
            case .success(let app):
                updateStatus = "Listo. Reiniciando Limpiecito…"
                if !Updater.installAndRelaunch(app) {
                    updating = false
                    updateStatus = "Descargué la versión nueva, pero no pude reemplazar la app."
                    message = updateStatus
                }
            case .failure(let err):
                updating = false
                updateStatus = err
                message = "No pude instalar la actualización. Puedes descargarla a mano desde GitHub."
            }
        } catch {
            updating = false
            updateStatus = "No pude descargar la actualización: \(error.localizedDescription)"
            message = updateStatus
        }
    }

    // Aviso de Acceso total al disco
    @Published var hasFDA = Scanner.hasFullDiskAccess()
    func recheckFDA() { hasFDA = Scanner.hasFullDiskAccess() }
}

extension String: Error {}

// MARK: - Estado de las vistas

final class UIState: ObservableObject {
    @Published var showWelcome = !UserDefaults.standard.bool(forKey: "bienvenidaVista")
    @Published var selection: Category? = .resumen
    @Published var selected: URL?
    @Published var confirm = false
}

// MARK: - App

@main
struct LimpiecitoApp: App {
    @StateObject private var store = Store()

    var body: some Scene {
        WindowGroup("Limpiecito", id: "main") {
            ContentView(store: store).tint(.papaya)
        }
        .commands {
            CommandGroup(replacing: .appInfo) { AboutCommand() }
            CommandGroup(replacing: .help) {
                Button("Colaborar con Punto Papaya") { NSWorkspace.shared.open(collaborateURL) }
                Button("Sitio de Punto Papaya") { NSWorkspace.shared.open(websiteURL) }
            }
        }
        Window("Acerca de Limpiecito", id: "about") {
            AboutView()
        }
        .windowResizability(.contentSize)
        MenuBarExtra {
            MenuContent(store: store)
        } label: {
            Text("\(Image(systemName: "sparkles")) \(store.freeText)")
        }
    }
}

struct MenuContent: View {
    @ObservedObject var store: Store
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Text("Disco: " + store.freeText)
        Divider()
        Button("Abrir Limpiecito") {
            openWindow(id: "main")
            NSApp.activate(ignoringOtherApps: true)
        }
        Button(store.cleaningAll ? "Limpiando…" : "Limpieza rápida (cachés y registros)") {
            Task { await store.cleanAll(includeTrash: false) }
        }
        .disabled(store.cleaningAll)
        Divider()
        Button("Colaborar con Punto Papaya") { NSWorkspace.shared.open(collaborateURL) }
        Button("Salir de Limpiecito") { NSApp.terminate(nil) }
    }
}

struct AboutCommand: View {
    @Environment(\.openWindow) private var openWindow
    var body: some View {
        Button("Acerca de Limpiecito") { openWindow(id: "about") }
    }
}

struct AboutView: View {
    var body: some View {
        VStack(spacing: 14) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable().frame(width: 96, height: 96)
            Wordmark(height: 34)
            Text("Versión \(appVersion)").font(.callout).foregroundStyle(.secondary)
            Text("Limpiador gratuito para Mac.\nHecho en Chile por Punto Papaya.")
                .multilineTextAlignment(.center)
                .font(.callout)
            HStack(spacing: 10) {
                CollaborateButton(prominent: true).buttonStyle(.borderedProminent)
                Button("puntopapaya.com") { NSWorkspace.shared.open(websiteURL) }
            }
            Text("Se entrega tal cual, sin garantías. Revisa siempre lo que vas a borrar.")
                .font(.caption2).foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
        }
        .padding(28)
        .frame(width: 360)
        .tint(.papaya)
    }
}

struct WelcomeView: View {
    let done: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Spacer()
                VStack(spacing: 10) {
                    Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 72, height: 72)
                    HStack(spacing: 6) {
                        Text("Bienvenido a").font(.title2.weight(.semibold))
                        Wordmark(height: 26)
                    }
                }
                Spacer()
            }
            VStack(alignment: .leading, spacing: 10) {
                point("magnifyingglass", "Escanea cachés, registros, cachés de edición, duplicados y archivos grandes.")
                point("trash", "Lo que borras pasa primero por la papelera. Solo vaciar la papelera es definitivo.")
                point("lock.open", "Para ver todo necesita Acceso total al disco. Te aviso arriba si falta.")
                point("heart", "Es gratis. Si te sirve, puedes colaborar con Punto Papaya.")
            }
            Text("Limpiecito se entrega tal cual, sin garantías. Revisa siempre lo que vas a borrar: Punto Papaya no se hace responsable por archivos eliminados.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                CollaborateButton(prominent: true)
                Spacer()
                Button("Empezar") { done() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(26)
        .frame(width: 460)
        .tint(.papaya)
    }

    func point(_ icon: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon).foregroundStyle(Color.papaya).frame(width: 18)
            Text(text).fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Vistas

struct ContentView: View {
    @ObservedObject var store: Store
    @StateObject private var ui = UIState()

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
            BrandLockup(height: 24)
                .padding(.horizontal, 20)
                .padding(.top, 14)
                .padding(.bottom, 10)
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(Category.allCases) { c in
                        let on = (ui.selection ?? .resumen) == c
                        Button {
                            ui.selection = c
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: c.icon)
                                    .frame(width: 20)
                                    .foregroundStyle(on ? Color.white : Color.papaya)
                                Text(c.title)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                                    .foregroundStyle(on ? Color.white : Color.primary)
                                Spacer(minLength: 4)
                                if store.scanning.contains(c) {
                                    ProgressView().controlSize(.small)
                                } else if c != .resumen, c != .apps, c != .actualizar, let t = store.total(c), t > 0 {
                                    Text(fmt(t)).font(.caption)
                                        .foregroundStyle(on ? Color.white.opacity(0.85) : Color.secondary)
                                }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 8).fill(on ? Color.papaya : Color.clear))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(10)
            }
            CollaborateButton()
                .controlSize(.large)
                .padding(.horizontal, 14)
                .padding(.bottom, 8)
            Text("Limpiecito by Punto Papaya")
                .font(.system(size: 9))
                .foregroundStyle(Color.primary.opacity(0.18))
                .frame(maxWidth: .infinity)
                .padding(.bottom, 8)
            }
            .frame(width: 240)
            .background(Color(nsColor: .underPageBackgroundColor))

            Divider()

            VStack(spacing: 0) {
                if !store.hasFDA {
                    HStack(spacing: 10) {
                        Image(systemName: "lock.fill").foregroundStyle(Color.papaya)
                        Text("Falta el Acceso total al disco. Sin él no puedo leer la papelera ni algunas carpetas.")
                            .font(.callout)
                        Spacer()
                        Button("Abrir Ajustes") { Scanner.openFullDiskAccessSettings() }
                        Button("Ya lo di") { store.recheckFDA() }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.papaya.opacity(0.12))
                    Divider()
                }
                if let r = store.newRelease {
                    HStack(spacing: 10) {
                        Image(systemName: "arrow.down.circle.fill").foregroundStyle(Color.papaya)
                        Text("Hay una versión nueva de Limpiecito (\(r.tag_name)).").font(.callout)
                        Spacer()
                        Button("Ver novedades") {
                            if let u = URL(string: r.html_url) { NSWorkspace.shared.open(u) }
                        }
                        Button(store.updating ? "Actualizando…" : "Actualizar ahora") {
                            Task { await store.installOnline() }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(store.updating)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.papaya.opacity(0.12))
                    Divider()
                }
            Group {
                switch ui.selection ?? .resumen {
                case .resumen: SummaryView(store: store) { ui.selection = $0 }
                case .apps: AppsView(store: store)
                case .actualizar: UpdateView(store: store)
                case let c: CategoryView(store: store, category: c).id(c)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
            .background(Color(nsColor: .windowBackgroundColor))
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            store.recheckFDA()
        }
        .frame(minWidth: 880, minHeight: 580)
        .sheet(isPresented: $ui.showWelcome) {
            WelcomeView {
                UserDefaults.standard.set(true, forKey: "bienvenidaVista")
                ui.showWelcome = false
            }
        }
        .alert("Limpiecito", isPresented: Binding(get: { store.message != nil },
                                               set: { if !$0 { store.message = nil } })) {
            Button("OK") {}
        } message: {
            Text(store.message ?? "")
        }
    }
}

struct Header: View {
    let category: Category
    var total: Int64? = nil

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: category.icon)
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 50, height: 50)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.papaya.gradient))
            VStack(alignment: .leading, spacing: 3) {
                Text(category.title).font(.title2.bold())
                Text(category.blurb).font(.callout).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            if let total { Text(fmt(total)).font(.title2.bold().monospacedDigit()) }
        }
        .padding(20)
    }
}

struct ItemRow: View {
    let item: Item
    let toggle: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Toggle("", isOn: Binding(get: { item.selected }, set: { _ in toggle() }))
                .toggleStyle(.checkbox)
                .labelsHidden()
                .disabled(item.isOriginal)
            Image(nsImage: NSWorkspace.shared.icon(forFile: item.url.path))
                .resizable().frame(width: 22, height: 22)
            VStack(alignment: .leading, spacing: 1) {
                Text(item.name).lineLimit(1).truncationMode(.middle)
                    .fontWeight(item.isOriginal ? .semibold : .regular)
                if !item.detail.isEmpty {
                    Text(item.detail).font(.caption).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
                }
            }
            Spacer()
            Text(fmt(item.size)).monospacedDigit().foregroundStyle(.secondary)
            Button {
                NSWorkspace.shared.activateFileViewerSelecting([item.url])
            } label: {
                Image(systemName: "magnifyingglass")
            }
            .buttonStyle(.borderless)
            .help("Mostrar en Finder")
        }
        .padding(.vertical, 2)
    }
}

struct CategoryView: View {
    @ObservedObject var store: Store
    let category: Category
    @StateObject private var ui = UIState()

    var list: [Item] { store.items[category] ?? [] }
    var selectedSize: Int64 { list.filter(\.selected).reduce(0) { $0 + $1.size } }
    var selectedCount: Int { list.filter(\.selected).count }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Header(category: category, total: store.total(category))
            HStack(spacing: 10) {
                Button {
                    Task { await store.scan(category) }
                } label: {
                    Label("Escanear", systemImage: "arrow.clockwise")
                }
                .disabled(store.scanning.contains(category))
                if !list.isEmpty {
                    Button("Marcar todo") { store.setAll(category, true) }
                    Button("Desmarcar") { store.setAll(category, false) }
                }
                Spacer()
                if selectedSize > 0 {
                    Text("Seleccionado: \(fmt(selectedSize))").foregroundStyle(.secondary)
                }
                Button(category == .papelera ? "Vaciar seleccionados" : "Mover a la papelera") {
                    ui.confirm = true
                }
                .buttonStyle(.borderedProminent)
                .disabled(selectedCount == 0)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
            Divider()

            if store.scanning.contains(category) {
                VStack(spacing: 8) {
                    ProgressView(category == .duplicados ? "Comparando archivos… puede tardar varios minutos" : "Escaneando…")
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if store.items[category] == nil {
                VStack(spacing: 10) {
                    Image(systemName: category.icon).font(.system(size: 40)).foregroundStyle(.tertiary)
                    Text("Aprieta Escanear para revisar esta sección.").foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if list.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "checkmark.circle").font(.system(size: 40)).foregroundStyle(.green)
                    Text("Nada que limpiar acá.").foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(list) { item in
                        ItemRow(item: item) { store.toggle(category, item.id) }
                    }
                }
            }
        }
        .task {
            if store.items[category] == nil && category != .duplicados {
                await store.scan(category)
            }
        }
        .confirmationDialog(
            category == .papelera
                ? "¿Borrar definitivamente \(selectedCount) elemento(s) (\(fmt(selectedSize)))?"
                : "¿Mover \(selectedCount) elemento(s) (\(fmt(selectedSize))) a la papelera?",
            isPresented: $ui.confirm
        ) {
            Button(category == .papelera ? "Borrar para siempre" : "Mover a la papelera", role: .destructive) {
                Task { await store.clean(category) }
            }
        } message: {
            Text(category == .papelera
                 ? "Esto no se puede deshacer."
                 : (category == .edicion
                    ? "Cierra Premiere, After Effects y DaVinci antes. Las previsualizaciones se vuelven a generar."
                    : "Podrás recuperarlos desde la papelera mientras no la vacíes."))
        }
    }
}

struct SummaryView: View {
    @ObservedObject var store: Store
    let go: (Category) -> Void
    @StateObject private var ui = UIState()
    private let cards: [Category] = [.cache, .logs, .edicion, .papelera, .duplicados, .descargas, .grandes, .inicio]

    var scanned: Bool { Category.safe.allSatisfy { store.items[$0] != nil } }

    var breakdown: String {
        Category.safe.map { "\($0.title): \(fmt(store.total($0) ?? 0))" }.joined(separator: "\n")
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 26) {
                VStack(spacing: 8) {
                    Image(systemName: "sparkles").font(.system(size: 44)).foregroundStyle(Color.papaya)
                    Text(store.items.isEmpty ? "Revisa qué está ocupando espacio"
                                             : "\(fmt(store.safeTotal)) que puedes liberar")
                        .font(.largeTitle.bold())
                    Text("Limpiar todo se lleva cachés, registros, cachés de edición y la papelera. Duplicados, archivos grandes y descargas los revisas tú.")
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 500)
                    HStack(spacing: 12) {
                        Button {
                            Task { await store.scanAll() }
                        } label: {
                            Text(store.scanning.contains(.resumen) ? "Escaneando…" : "Escanear").frame(width: 140)
                        }
                        .controlSize(.large)
                        .disabled(store.scanning.contains(.resumen) || store.cleaningAll)

                        Button {
                            ui.confirm = true
                        } label: {
                            Text(store.cleaningAll ? "Limpiando…" : "Limpiar todo").frame(width: 140)
                        }
                        .controlSize(.large)
                        .buttonStyle(.borderedProminent)
                        .disabled(!scanned || store.cleaningAll || store.safeTotal == 0)
                    }
                    .padding(.top, 8)
                    if !scanned {
                        Text("Escanea primero para ver qué se va a limpiar.").font(.caption).foregroundStyle(.secondary)
                    }
                    Text("Libre en el disco: \(store.freeText)").font(.callout).foregroundStyle(.secondary)
                }
                .padding(.top, 34)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 190), spacing: 14)], spacing: 14) {
                    ForEach(cards) { c in
                        Button { go(c) } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                Image(systemName: c.icon).font(.title2).foregroundStyle(Color.papaya)
                                Text(c.title).font(.headline)
                                Group {
                                    if store.scanning.contains(c) {
                                        ProgressView().controlSize(.small)
                                    } else if let t = store.total(c) {
                                        Text(fmt(t)).font(.title3.monospacedDigit())
                                    } else {
                                        Text("Sin escanear").foregroundStyle(.tertiary)
                                    }
                                }
                                .frame(height: 24, alignment: .leading)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16)
                            .background(.quaternary.opacity(0.6), in: RoundedRectangle(cornerRadius: 14))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 28)
            }
            .padding(.bottom, 28)
        }
        .confirmationDialog("¿Limpiar todo (\(fmt(store.safeTotal)))?", isPresented: $ui.confirm) {
            Button("Limpiar todo", role: .destructive) {
                Task { await store.cleanAll(includeTrash: true) }
            }
        } message: {
            Text(breakdown + "\n\nLa papelera se vacía para siempre; el resto va a la papelera. Cierra Premiere, After Effects y DaVinci antes.")
        }
    }
}

struct AppsView: View {
    @ObservedObject var store: Store
    @StateObject private var ui = UIState()

    var apps: [Item] { store.items[.apps] ?? [] }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Header(category: .apps)
            HStack {
                Button {
                    Task { await store.scan(.apps) }
                } label: {
                    Label("Buscar apps", systemImage: "arrow.clockwise")
                }
                .disabled(store.scanning.contains(.apps))
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
            Divider()

            if store.scanning.contains(.apps) {
                ProgressView("Buscando apps…").frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if store.items[.apps] == nil {
                Text("Aprieta Buscar apps para ver lo que tienes instalado.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                HSplitView {
                    List(apps, selection: $ui.selected) { app in
                        HStack(spacing: 8) {
                            Image(nsImage: NSWorkspace.shared.icon(forFile: app.url.path))
                                .resizable().frame(width: 24, height: 24)
                            Text(app.name).lineLimit(1)
                            Spacer()
                            Text(fmt(app.size)).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .frame(minWidth: 260, idealWidth: 300)

                    detail.frame(minWidth: 380, maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .task {
            if store.items[.apps] == nil { await store.scan(.apps) }
        }
    }

    @ViewBuilder
    var detail: some View {
        if let id = ui.selected, let app = apps.first(where: { $0.id == id }) {
            let rest = store.leftovers[id] ?? []
            let total = app.size + rest.filter(\.selected).reduce(0) { $0 + $1.size }
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    Image(nsImage: NSWorkspace.shared.icon(forFile: app.url.path))
                        .resizable().frame(width: 56, height: 56)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(app.name).font(.title2.bold())
                        Text(app.detail).font(.caption).foregroundStyle(.secondary)
                        Text("App: \(fmt(app.size))").font(.callout)
                    }
                }
                Text("Restos en tu Biblioteca").font(.headline)
                if store.leftovers[id] == nil {
                    ProgressView().frame(maxWidth: .infinity)
                } else if rest.isEmpty {
                    Text("No encontré restos de esta app.").foregroundStyle(.secondary)
                } else {
                    List {
                        ForEach(rest) { item in
                            ItemRow(item: item) { store.toggleLeftover(id, item.id) }
                        }
                    }
                }
                Spacer(minLength: 0)
                HStack {
                    Text("Total a liberar: \(fmt(total))").foregroundStyle(.secondary)
                    Spacer()
                    Button("Desinstalar") { ui.confirm = true }.buttonStyle(.borderedProminent)
                }
            }
            .padding(20)
            .task(id: id) { await store.loadLeftovers(app) }
            .confirmationDialog("¿Desinstalar \(app.name)?", isPresented: $ui.confirm) {
                Button("Mover a la papelera", role: .destructive) {
                    ui.selected = nil
                    Task { await store.uninstall(app) }
                }
            } message: {
                Text("La app y los restos marcados van a la papelera. Puedes recuperarlos mientras no la vacíes.")
            }
        } else {
            Text("Elige una app de la lista.")
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

struct UpdateView: View {
    @ObservedObject var store: Store

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Header(category: .actualizar)
            Divider()
            VStack(alignment: .leading, spacing: 16) {
                Text("Versión instalada: \(appVersion)").font(.headline)
                Text("Limpiecito revisa si hay una versión nueva cada vez que la abres. Si la hay, te avisa arriba y se actualiza sola con un clic. Después de actualizar, macOS puede pedirte de nuevo el Acceso total al disco.")
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 12) {
                    if let r = store.newRelease {
                        Button {
                            Task { await store.installOnline() }
                        } label: {
                            Label(store.updating ? "Actualizando…" : "Actualizar a \(r.tag_name)", systemImage: "arrow.down.circle")
                        }
                        .buttonStyle(.borderedProminent)
                    } else {
                        Button {
                            Task { await store.checkOnline(manual: true) }
                        } label: {
                            Label(store.checkingOnline ? "Buscando…" : "Buscar actualizaciones", systemImage: "arrow.triangle.2.circlepath")
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(store.checkingOnline)
                    }
                    Button {
                        Task { await store.checkUpdate() }
                    } label: {
                        Label("Elegir archivo…", systemImage: "folder")
                    }
                    .help("Instalar desde un Limpiecito.dmg que ya descargaste")
                }
                .controlSize(.large)
                .disabled(store.updating)
                if store.updating { ProgressView().controlSize(.small) }
                if !store.updateStatus.isEmpty {
                    ScrollView {
                        Text(store.updateStatus)
                            .font(.callout.monospaced())
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxHeight: 220)
                }
                Spacer()
            }
            .padding(20)
        }
    }
}

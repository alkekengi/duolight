import Foundation

// Writes the website: one page for each language in Tools/site, all from Tools/site/page.html.
// Names of buttons come from the app's own translations, so that they are always the same.
// Usage: swift Tools/make-site.swift [https://the-address-of-the-site]

func stop(_ message: String) -> Never { print("error: \(message)"); exit(1) }

let address = CommandLine.arguments.count > 1 ? CommandLine.arguments[1].trimmingCharacters(in: ["/"]) : ""
let names = [("en", "English"), ("it", "Italiano"), ("nap", "Napulitano"), ("fr", "Français"),
             ("de", "Deutsch"), ("hr", "Hrvatski"), ("ru", "Русский"), ("he", "עברית")]
// Neapolitan has its page, /nap/, but the footer and search engines do not point to it.
let listed = names.filter { $0.0 != "nap" }
guard let page = try? String(contentsOfFile: "Tools/site/page.html", encoding: .utf8) else { stop("run this from the project folder") }

func folder(_ language: String) -> String { language == "en" ? "" : "\(language)/" }

for (language, _) in names {
    guard let data = FileManager.default.contents(atPath: "Tools/site/\(language).json"),
          let texts = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { stop("\(language).json is not valid") }
    guard let app = NSDictionary(contentsOfFile: "Resources/\(language).lproj/Localizable.strings") as? [String: String] else { stop("no app translation for \(language)") }
    var unused = Set(texts.keys)
    func value<T>(_ key: String) -> T {
        unused.remove(key)
        guard let value = texts[key] as? T else { stop("\(language).json: “\(key)” is missing or wrong") }
        return value
    }
    func fromApp(_ key: String) -> String { app[key] ?? { stop("\(language): the app has no “\(key)”") }() }

    let root = language == "en" ? "" : "../"
    var made: [String: String] = ["lang": language, "dir": language == "he" ? "rtl" : "ltr", "root": root]

    let fit: [String: Double] = value("fit")
    made["fit"] = ["h", "hp", "w", "wp"].map { name in
        guard let number = fit[name] else { stop("\(language).json: “fit” needs \(name)") }
        return "--\(name): \(number)"
    }.joined(separator: "; ")

    let h1: [String] = value("h1")
    guard h1.count == 4 else { stop("\(language).json: “h1” needs four parts") }
    let spans = h1.map { "<span>\($0)</span>" }
    made["h1"] = "\(spans[0]) \(spans[1])<br> \(spans[2]) \(spans[3])"
    made["list"] = (value("list") as [String]).map { "<li>\($0)</li>" }.joined()
    made["answers"] = (value("answers") as [[String]]).map { "    <li><p class=\"say\">\($0[0])</p><small>\($0[1])</small></li>\n" }.joined()
    made["languages"] = listed.map { code, name in
        let link = folder(code).isEmpty && root.isEmpty ? "./" : root + folder(code)
        return "<a href=\"\(link)\" lang=\"\(code)\" hreflang=\"\(code)\"\(code == language ? " aria-current=\"page\"" : "")>\(name)</a>"
    }.joined()

    // Search engines and shared links only accept full addresses.
    made["addresses"] = address.isEmpty ? "<meta property=\"og:image\" content=\"\(root)social-preview.jpg\">" :
        (["<link rel=\"canonical\" href=\"\(address)/\(folder(language))\">"]
         + listed.map { "<link rel=\"alternate\" hreflang=\"\($0.0)\" href=\"\(address)/\(folder($0.0))\">" }
         + ["<link rel=\"alternate\" hreflang=\"x-default\" href=\"\(address)/\">",
            "<meta property=\"og:url\" content=\"\(address)/\(folder(language))\">",
            "<meta property=\"og:image\" content=\"\(address)/social-preview.jpg\">"]).joined(separator: "\n")

    var script: [String: Any] = value("script")
    script["copy"] = value("copy") as String
    script["lightButton"] = fromApp("Light")
    script["darkButton"] = fromApp("Dark")
    script["autoButton"] = fromApp("Auto")
    made["js"] = String(decoding: try! JSONSerialization.data(withJSONObject: script, options: [.sortedKeys, .withoutEscapingSlashes]), as: UTF8.self)

    let result = page.replacing(#/{{(app:)?([^}]+)}}/#) { match in
        let key = String(match.2)
        return match.1 != nil ? fromApp(key) : made[key] ?? value(key)
    }
    guard unused.isEmpty else { stop("\(language).json: nobody uses \(unused.sorted().joined(separator: ", "))") }
    try! FileManager.default.createDirectory(atPath: "site/\(folder(language))", withIntermediateDirectories: true)
    try! result.write(toFile: "site/\(folder(language))index.html", atomically: true, encoding: .utf8)
}
try? FileManager.default.removeItem(atPath: "site/404.html")
try! FileManager.default.copyItem(atPath: "Tools/site/404.html", toPath: "site/404.html")
if !address.isEmpty {
    let pages = listed.map { "  <url><loc>\(address)/\(folder($0.0))</loc></url>" }.joined(separator: "\n")
    try! "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<urlset xmlns=\"http://www.sitemaps.org/schemas/sitemap/0.9\">\n\(pages)\n</urlset>\n".write(toFile: "site/sitemap.xml", atomically: true, encoding: .utf8)
    try! "User-agent: *\nAllow: /\n\nSitemap: \(address)/sitemap.xml\n".write(toFile: "site/robots.txt", atomically: true, encoding: .utf8)
}
print("OK -> site, \(names.count) languages")
if address.isEmpty { print("No address given: shared links will not show the picture. Before going online: ./make-site.sh https://the-address") }

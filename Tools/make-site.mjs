// Writes the website: one page for each language in Tools/site, all from Tools/site/page.html.
// Names of buttons come from the app's own translations, so that they are always the same.
// It needs only Node, so that Cloudflare can run it too. Usage: node Tools/make-site.mjs
import { copyFileSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";

process.chdir(resolve(dirname(fileURLToPath(import.meta.url)), ".."));
const stop = (message) => { console.error(`error: ${message}`); process.exit(1); };
const read = (path) => { try { return readFileSync(path, "utf8"); } catch { return stop(`cannot read ${path}`); } };

/** Where the website is. Search engines and shared links only accept full addresses. */
const address = "https://duolight.alkekengi.workers.dev";
const names = [["en", "English"], ["it", "Italiano"], ["fr", "Français"], ["de", "Deutsch"],
               ["hr", "Hrvatski"], ["ru", "Русский"], ["he", "עברית"]];
const page = read("Tools/site/page.html");
const folder = (language) => language === "en" ? "" : `${language}/`;

/** The texts of the app: lines like "English" = "Translation"; */
function appTexts(language) {
  const file = read(`Resources/${language}.lproj/Localizable.strings`), texts = {};
  const plain = (text) => text.replace(/\\(.)/gs, (_, sign) => ({ n: "\n", t: "\t" })[sign] ?? sign);
  for (const [, key, value] of file.matchAll(/^\s*"((?:[^"\\]|\\.)*)"\s*=\s*"((?:[^"\\]|\\.)*)"\s*;/gm)) texts[plain(key)] = plain(value);
  return texts;
}

for (const [language] of names) {
  let texts;
  try { texts = JSON.parse(read(`Tools/site/${language}.json`)); } catch { stop(`${language}.json is not valid`); }
  const app = appTexts(language), unused = new Set(Object.keys(texts));
  const value = (key, right = (text) => typeof text === "string") => {
    unused.delete(key);
    return Object.hasOwn(texts, key) && right(texts[key]) ? texts[key] : stop(`${language}.json: “${key}” is missing or wrong`);
  };
  const object = (it) => it !== null && typeof it === "object" && !Array.isArray(it);
  const fromApp = (key) => app[key] ?? stop(`${language}: the app has no “${key}”`);

  const root = language === "en" ? "" : "../";
  const made = { lang: language, dir: language === "he" ? "rtl" : "ltr", root };

  const fit = value("fit", object);
  made.fit = ["h", "hp", "w", "wp"].map((name) => {
    if (typeof fit[name] !== "number") stop(`${language}.json: “fit” needs ${name}`);
    return `--${name}: ${Number.isInteger(fit[name]) ? fit[name].toFixed(1) : fit[name]}`;
  }).join("; ");

  const h1 = value("h1", Array.isArray);
  if (h1.length !== 4) stop(`${language}.json: “h1” needs four parts`);
  const spans = h1.map((part) => `<span>${part}</span>`);
  made.h1 = `${spans[0]} ${spans[1]}<br> ${spans[2]} ${spans[3]}`;
  made.list = value("list", Array.isArray).map((item) => `<li>${item}</li>`).join("");
  made.answers = value("answers", Array.isArray).map(([say, small]) => `    <li><p class="say">${say}</p><small>${small}</small></li>\n`).join("");
  made.languages = names.map(([code, name]) =>
    `<a href="${root + folder(code) || "./"}" lang="${code}" hreflang="${code}"${code === language ? ' aria-current="page"' : ""}>${name}</a>`).join("");

  made.addresses = [`<link rel="canonical" href="${address}/${folder(language)}">`,
    ...names.map(([code]) => `<link rel="alternate" hreflang="${code}" href="${address}/${folder(code)}">`),
    `<link rel="alternate" hreflang="x-default" href="${address}/">`,
    `<meta property="og:url" content="${address}/${folder(language)}">`,
    `<meta property="og:image" content="${address}/social-preview.jpg">`].join("\n");

  const script = { ...value("script", object), copy: value("copy"),
    lightButton: fromApp("Light"), darkButton: fromApp("Dark"), autoButton: fromApp("Auto") };
  made.js = JSON.stringify(Object.fromEntries(Object.entries(script).sort(([a], [b]) => a < b ? -1 : 1)));

  const result = page.replace(/{{(app:)?([^}]+)}}/g, (_, fromTheApp, key) => fromTheApp ? fromApp(key) : made[key] ?? value(key));
  if (unused.size) stop(`${language}.json: nobody uses ${[...unused].sort().join(", ")}`);
  mkdirSync(`site/${folder(language)}`, { recursive: true });
  writeFileSync(`site/${folder(language)}index.html`, result);
}
copyFileSync("Tools/site/404.html", "site/404.html");
const pages = names.map(([code]) => `  <url><loc>${address}/${folder(code)}</loc></url>`).join("\n");
writeFileSync("site/sitemap.xml", `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n${pages}\n</urlset>\n`);
writeFileSync("site/robots.txt", `User-agent: *\nAllow: /\n\nSitemap: ${address}/sitemap.xml\n`);
console.log(`OK -> site, ${names.length} languages`);

// Détoure l'écusson peint : retire le disque de papier crème qui l'entoure
// tout en gardant le relief (ombres et reflets du gaufrage), la dorure et le laurier.
//
// Principe « couleur vers transparence » : la couleur du papier est estimée,
// puis chaque pixel est décomposé en « encre posée sur ce papier ». Le papier
// devient transparent ; ce qui est plus sombre (ombres, dorure) ou plus clair
// (reflets) que lui reste, avec l'opacité juste nécessaire.
//
// Utilisation : swiftc -O tools/crest-alpha.swift -o /tmp/crest && /tmp/crest <entrée> <sortie.png>

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let knee: Float = 0.12      // sous cette opacité, le grain du papier disparaît tout à fait
let kneeSoft: Float = 0.05  // largeur de la transition du seuil
let lightMargin: Float = 0.045
let lightKnee: Float = 0.3    // seuil propre aux reflets
let coreAlpha: Float = 0.45   // opacité à partir de laquelle un pixel fait partie du dessin
let haloKeep: Float = 4       // en deçà (px, image de 1080), le contour reste intact
let haloGone: Float = 16      // au-delà, plus rien ne subsiste autour des formes
let shadowKnee: Float = 0.24  // seuil des ombres grises faibles, hors du cœur

let args = CommandLine.arguments
guard args.count == 3 else { print("Usage : crest <entrée> <sortie.png>"); exit(1) }

let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: args[1]) as CFURL, nil)!
let img = CGImageSourceCreateImageAtIndex(src, 0, nil)!
let w = img.width, h = img.height
let space = CGColorSpace(name: CGColorSpace.sRGB)!
var px = [UInt8](repeating: 0, count: w * h * 4)
let ctx = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                    space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))

// 1. Couleur du papier : médiane des pixels opaques, clairs et peu saturés.
var rs = [Float](), gs = [Float](), bs = [Float]()
for i in stride(from: 0, to: px.count, by: 4 * 7) {
  let a = Float(px[i + 3]) / 255
  guard a > 0.9 else { continue }
  let r = Float(px[i]) / 255 / a, g = Float(px[i + 1]) / 255 / a, b = Float(px[i + 2]) / 255 / a
  let mx = max(r, g, b), mn = min(r, g, b)
  if mx > 0.82 && (mx - mn) / mx < 0.14 { rs.append(r); gs.append(g); bs.append(b) }
}
func median(_ v: [Float]) -> Float { v.sorted()[v.count / 2] }
let paper = [median(rs), median(gs), median(bs)]
print(String(format: "papier estimé : %.0f %.0f %.0f (%d échantillons)",
             paper[0] * 255, paper[1] * 255, paper[2] * 255, rs.count))

func smoothstep(_ a: Float, _ b: Float, _ x: Float) -> Float {
  let t = min(max((x - a) / (b - a), 0), 1); return t * t * (3 - 2 * t)
}

// 2. Le papier n'est pas uniforme (plus clair au centre, lavis plus soutenu au bord) :
//    sa couleur est estimée par zones de `cell` pixels, puis lissée et interpolée.
let cell = 24
let gw = (w + cell - 1) / cell, gh = (h + cell - 1) / cell
var grid = [[Float]](repeating: [0, 0, 0, 0], count: gw * gh) // r, g, b, nombre
for y in 0..<h {
  for x in 0..<w {
    let i = (y * w + x) * 4
    let a = Float(px[i + 3]) / 255
    guard a > 0.3 else { continue }
    let r = Float(px[i]) / 255 / a, g = Float(px[i + 1]) / 255 / a, b = Float(px[i + 2]) / 255 / a
    guard abs(r - paper[0]) < 0.09, abs(g - paper[1]) < 0.09, abs(b - paper[2]) < 0.09 else { continue }
    let k = (y / cell) * gw + x / cell
    grid[k][0] += r; grid[k][1] += g; grid[k][2] += b; grid[k][3] += 1
  }
}
var bg = [[Float]](repeating: paper, count: gw * gh)
var known = [Bool](repeating: false, count: gw * gh)
for k in 0..<grid.count where grid[k][3] > 20 {
  bg[k] = [grid[k][0] / grid[k][3], grid[k][1] / grid[k][3], grid[k][2] / grid[k][3]]; known[k] = true
}
// Zones sans papier visible (dorure, feuillage) : remplies depuis leurs voisines.
for _ in 0..<40 {
  var changed = false
  var nb = bg, nk = known
  for gy in 0..<gh { for gx in 0..<gw where !known[gy * gw + gx] {
    var acc: [Float] = [0, 0, 0]; var n: Float = 0
    for (dx, dy) in [(-1, 0), (1, 0), (0, -1), (0, 1)] {
      let x = gx + dx, y = gy + dy
      if x >= 0, y >= 0, x < gw, y < gh, known[y * gw + x] {
        for c in 0..<3 { acc[c] += bg[y * gw + x][c] }; n += 1
      }
    }
    if n > 0 { nb[gy * gw + gx] = acc.map { $0 / n }; nk[gy * gw + gx] = true; changed = true }
  } }
  bg = nb; known = nk
  if !changed { break }
}
for _ in 0..<2 { // lissage 3×3
  var nb = bg
  for gy in 0..<gh { for gx in 0..<gw {
    var acc: [Float] = [0, 0, 0]; var n: Float = 0
    for dy in -1...1 { for dx in -1...1 {
      let x = gx + dx, y = gy + dy
      if x >= 0, y >= 0, x < gw, y < gh { for c in 0..<3 { acc[c] += bg[y * gw + x][c] }; n += 1 }
    } }
    nb[gy * gw + gx] = acc.map { $0 / n }
  } }
  bg = nb
}
func paperAt(_ x: Int, _ y: Int) -> [Float] {
  let fx = min(max(Float(x) / Float(cell) - 0.5, 0), Float(gw - 1))
  let fy = min(max(Float(y) / Float(cell) - 0.5, 0), Float(gh - 1))
  let x0 = Int(fx), y0 = Int(fy), x1 = min(x0 + 1, gw - 1), y1 = min(y0 + 1, gh - 1)
  let tx = fx - Float(x0), ty = fy - Float(y0)
  return (0..<3).map { c in
    let top = bg[y0 * gw + x0][c] * (1 - tx) + bg[y0 * gw + x1][c] * tx
    let bot = bg[y1 * gw + x0][c] * (1 - tx) + bg[y1 * gw + x1][c] * tx
    return top * (1 - ty) + bot * ty
  }
}

// 3. Décomposition de chaque pixel en « encre » sur le papier local.
var alphas = [Float](repeating: 0, count: w * h)
var sats = [Float](repeating: 0, count: w * h)
var colors = [Float](repeating: 0, count: w * h * 3)
for y in 0..<h {
  for x in 0..<w {
    let i = (y * w + x) * 4
    let a0 = Float(px[i + 3]) / 255
    if a0 == 0 { continue }
    let p = paperAt(x, y)
    var c = [Float(px[i]) / 255 / a0, Float(px[i + 1]) / 255 / a0, Float(px[i + 2]) / 255 / a0]
    var dark: Float = 0
    for k in 0..<3 {
      // Plus sombre que le papier : ombre, dorure, feuillage.
      if c[k] < p[k] { dark = max(dark, (p[k] - c[k]) / max(p[k], 1e-4)) }
    }
    // Plus clair que le papier : seulement les vrais reflets du gaufrage (luminance),
    // avec un seuil plus strict pour ne pas laisser de voile clair autour.
    let lc = 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]
    let lp = 0.2126 * p[0] + 0.7152 * p[1] + 0.0722 * p[2]
    var light: Float = lc > lp + lightMargin ? (lc - lp - lightMargin) / max(1 - lp, 1e-4) : 0
    light *= smoothstep(lightKnee - kneeSoft, lightKnee + kneeSoft, light)
    var alpha = min(max(dark, light), 1)
    if alpha > 1e-4 {
      for k in 0..<3 { c[k] = min(max((c[k] - p[k]) / alpha + p[k], 0), 1) }
    }
    // Seuil doux : efface la texture résiduelle du disque sans couper les fins détails.
    alpha *= smoothstep(knee - kneeSoft, knee + kneeSoft, alpha)
    let j = y * w + x
    alphas[j] = alpha * a0
    let mx = max(c[0], c[1], c[2]), mn = min(c[0], c[1], c[2])
    sats[j] = mx > 1e-4 ? (mx - mn) / mx : 0
    for k in 0..<3 { colors[j * 3 + k] = c[k] }
  }
}

// 4. Halo : les ombres portées et le voile gris du disque restent faiblement opaques
//    autour des formes. On mesure la distance de chaque pixel au « cœur » du dessin
//    (opacité franche) et on efface progressivement ce qui en est éloigné ; les ombres
//    désaturées sont traitées plus sévèrement que la dorure et le feuillage.
var dist = [Float](repeating: 1e9, count: w * h)
for j in 0..<(w * h) where alphas[j] > coreAlpha { dist[j] = 0 }
let d1: Float = 1, d2: Float = 1.4142
for y in 0..<h { for x in 0..<w { // passe avant (chanfrein)
  let j = y * w + x; var d = dist[j]
  if x > 0 { d = min(d, dist[j - 1] + d1) }
  if y > 0 {
    d = min(d, dist[j - w] + d1)
    if x > 0 { d = min(d, dist[j - w - 1] + d2) }
    if x < w - 1 { d = min(d, dist[j - w + 1] + d2) }
  }
  dist[j] = d
} }
for y in stride(from: h - 1, through: 0, by: -1) { for x in stride(from: w - 1, through: 0, by: -1) {
  let j = y * w + x; var d = dist[j]
  if x < w - 1 { d = min(d, dist[j + 1] + d1) }
  if y < h - 1 {
    d = min(d, dist[j + w] + d1)
    if x < w - 1 { d = min(d, dist[j + w + 1] + d2) }
    if x > 0 { d = min(d, dist[j + w - 1] + d2) }
  }
  dist[j] = d
} }

for j in 0..<(w * h) {
  var a = alphas[j]
  let i = j * 4
  if a > 0 && dist[j] > 0 {
    // Ombre = peu saturée ; dorure et feuillage gardent plus de marge.
    let shadow = 1 - smoothstep(0.12, 0.3, sats[j])
    let reach = haloKeep + (haloGone - haloKeep) * (1 - shadow) // portée en pixels
    a *= 1 - smoothstep(haloKeep * (1 - 0.5 * shadow), reach, dist[j])
    // Seuil plus haut pour les ombres faibles, même près des formes.
    let k = knee + (shadowKnee - knee) * shadow
    a *= smoothstep(k - kneeSoft, k + kneeSoft, a)
  }
  px[i] = UInt8(min(colors[j * 3] * a * 255 + 0.5, 255))
  px[i + 1] = UInt8(min(colors[j * 3 + 1] * a * 255 + 0.5, 255))
  px[i + 2] = UInt8(min(colors[j * 3 + 2] * a * 255 + 0.5, 255))
  px[i + 3] = UInt8(min(a * 255 + 0.5, 255))
}

let out = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                    space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.makeImage()!
let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: args[2]) as CFURL,
                                           UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, out, nil)
CGImageDestinationFinalize(dest)
print("écrit : \(args[2])")

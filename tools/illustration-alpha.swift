// Détoure une illustration à l'aquarelle peinte sur papier blanc : le papier devient
// transparent, le pigment reste, avec l'opacité juste nécessaire. Les lavis les plus
// légers restent donc des lavis légers, et se posent sur le fond papier du site sans
// halo ni contour de découpe.
//
// Principe « couleur vers transparence » : chaque pixel est décomposé en pigment posé
// sur la couleur du papier (estimée sur le pourtour de l'image).
// Accepte aussi une image déjà détourée : elle est d'abord reposée sur papier blanc.
// L'image est ensuite recadrée au plus près du dessin, avec une petite marge.
//
// Option --plein (scènes peintes en entier, comme le salon) : le cœur de l'illustration
// reste opaque, pour que ses blancs et ses tons clairs (moulures, reflets, plafond) ne
// deviennent pas transparents ; seuls les bords gardent leur transparence progressive.
//
// Utilisation :
//   swiftc -O tools/illustration-alpha.swift -o /tmp/illu-alpha
//   /tmp/illu-alpha <entrée> <sortie.png> [--plein]

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let knee: Float = 0.035    // sous cette opacité : grain du papier et bruit de compression, effacés
let kneeSoft: Float = 0.02
let margin = 12            // marge gardée autour du dessin après recadrage (px)

let args = CommandLine.arguments
guard args.count >= 3 else { print("Usage : illu-alpha <entrée> <sortie.png> [--plein]"); exit(1) }
let keepInterior = args.dropFirst(3).contains("--plein")
let img = CGImageSourceCreateImageAtIndex(
  CGImageSourceCreateWithURL(URL(fileURLWithPath: args[1]) as CFURL, nil)!, 0, nil)!
let w = img.width, h = img.height
let space = CGColorSpace(name: CGColorSpace.sRGB)!
var px = [UInt8](repeating: 0, count: w * h * 4)
CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: space,
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  .draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))

// 0. Une image déjà détourée « à l'emporte-pièce » est d'abord reposée sur du papier
//    blanc : ses lavis opaques et ses liserés redeviennent du pigment sur papier.
for i in stride(from: 0, to: px.count, by: 4) {
  let a = Int(px[i + 3])
  for k in 0..<3 { px[i + k] = UInt8(min(Int(px[i + k]) + (255 - a), 255)) }
  px[i + 3] = 255
}

// 1. Couleur du papier : médiane des pixels d'une bande de 8 px sur le pourtour.
var rs = [Float](), gs = [Float](), bs = [Float]()
for y in 0..<h { for x in 0..<w where x < 8 || y < 8 || x >= w - 8 || y >= h - 8 {
  let i = (y * w + x) * 4
  rs.append(Float(px[i]) / 255); gs.append(Float(px[i + 1]) / 255); bs.append(Float(px[i + 2]) / 255)
} }
func median(_ v: [Float]) -> Float { v.sorted()[v.count / 2] }
let paper = [median(rs), median(gs), median(bs)]
print(String(format: "papier : %.0f %.0f %.0f", paper[0] * 255, paper[1] * 255, paper[2] * 255))

func smoothstep(_ a: Float, _ b: Float, _ x: Float) -> Float {
  let t = min(max((x - a) / (b - a), 0), 1); return t * t * (3 - 2 * t)
}

// 2. Opacité du pigment : ce qu'il faut de couleur sur le papier pour obtenir le pixel.
var alphas = [Float](repeating: 0, count: w * h)
var rawAlphas = alphas // avant le seuil doux : sert à retrouver la couleur du pigment
for j in 0..<(w * h) {
  let i = j * 4
  var alpha: Float = 0
  for k in 0..<3 {
    let c = Float(px[i + k]) / 255
    if c < paper[k] { alpha = max(alpha, (paper[k] - c) / paper[k]) }
  }
  rawAlphas[j] = alpha
  alphas[j] = alpha * smoothstep(knee - kneeSoft, knee + kneeSoft, alpha)
}

// 3. Option --plein : le cœur de la scène reste opaque, quelle que soit sa clarté.
//    a) Silhouette de la scène : opacité très floutée, au-dessus d'un seuil bas ;
//       les zones claires enclavées (fenêtre, cheminée) ne touchent pas le bord : comblées.
//    b) Distance de chaque pixel au dehors de cette silhouette : au-delà d'une bande de
//       bord, opacité pleine ; dans la bande, la transparence progressive d'origine.
if keepInterior {
  let r = max(w, h) / 45
  var blur = alphas
  var tmp = blur
  for _ in 0..<3 { // trois flous en boîte ≈ flou gaussien
    for y in 0..<h { // horizontal
      var acc: Float = 0
      for x in -r...r { acc += blur[y * w + min(max(x, 0), w - 1)] }
      for x in 0..<w {
        tmp[y * w + x] = acc / Float(2 * r + 1)
        acc += blur[y * w + min(x + r + 1, w - 1)] - blur[y * w + max(x - r, 0)]
      }
    }
    for x in 0..<w { // vertical
      var acc: Float = 0
      for y in -r...r { acc += tmp[min(max(y, 0), h - 1) * w + x] }
      for y in 0..<h {
        blur[y * w + x] = acc / Float(2 * r + 1)
        acc += tmp[min(y + r + 1, h - 1) * w + x] - tmp[max(y - r, 0) * w + x]
      }
    }
  }
  // Dehors : pixels sous le seuil reliés au pourtour de l'image.
  var outside = [Bool](repeating: false, count: w * h)
  var stack = [Int]()
  for x in 0..<w { stack.append(x); stack.append((h - 1) * w + x) }
  for y in 0..<h { stack.append(y * w); stack.append(y * w + w - 1) }
  while let j = stack.popLast() {
    if outside[j] || blur[j] >= 0.16 { continue }
    outside[j] = true
    let x = j % w, y = j / w
    if x > 0 { stack.append(j - 1) }
    if x < w - 1 { stack.append(j + 1) }
    if y > 0 { stack.append(j - w) }
    if y < h - 1 { stack.append(j + w) }
  }
  // Distance au dehors (chanfrein 1 / √2).
  var dist = [Float](repeating: 1e9, count: w * h)
  for j in 0..<(w * h) where outside[j] { dist[j] = 0 }
  for y in 0..<h { for x in 0..<w {
    let j = y * w + x; var d = dist[j]
    if x > 0 { d = min(d, dist[j - 1] + 1) }
    if y > 0 {
      d = min(d, dist[j - w] + 1)
      if x > 0 { d = min(d, dist[j - w - 1] + 1.4142) }
      if x < w - 1 { d = min(d, dist[j - w + 1] + 1.4142) }
    }
    dist[j] = d
  } }
  for y in stride(from: h - 1, through: 0, by: -1) { for x in stride(from: w - 1, through: 0, by: -1) {
    let j = y * w + x; var d = dist[j]
    if x < w - 1 { d = min(d, dist[j + 1] + 1) }
    if y < h - 1 {
      d = min(d, dist[j + w] + 1)
      if x < w - 1 { d = min(d, dist[j + w + 1] + 1.4142) }
      if x > 0 { d = min(d, dist[j + w - 1] + 1.4142) }
    }
    dist[j] = d
  } }
  let band0 = Float(r), band1 = Float(r) * 3.5 // bande de bord laissée à l'aquarelle
  for j in 0..<(w * h) {
    let inner = smoothstep(band0, band1, dist[j])
    if inner > alphas[j] { alphas[j] = inner; rawAlphas[j] = inner }
  }
}

// 4. Couleur du pigment, telle que posée sur le papier elle redonne le pixel d'origine.
var minX = w, minY = h, maxX = 0, maxY = 0
for y in 0..<h { for x in 0..<w {
  let j = y * w + x, i = j * 4
  let alpha = alphas[j]
  for k in 0..<3 {
    let c = Float(px[i + k]) / 255
    let ra = rawAlphas[j]
    let col = ra > 1e-4 ? min(max((c - paper[k]) / ra + paper[k], 0), 1) : 0
    px[i + k] = UInt8(min(col * alpha * 255 + 0.5, 255))
  }
  px[i + 3] = UInt8(min(alpha * 255 + 0.5, 255))
  if alpha > 0.06 { minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y) }
} }

// 5. Recadrage au plus près du dessin.
let x0 = max(minX - margin, 0), y0 = max(minY - margin, 0)
let x1 = min(maxX + margin, w - 1), y1 = min(maxY + margin, h - 1)
let full = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                     space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.makeImage()!
let out = full.cropping(to: CGRect(x: x0, y: y0, width: x1 - x0 + 1, height: y1 - y0 + 1))!
let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: args[2]) as CFURL,
                                           UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, out, nil)
CGImageDestinationFinalize(dest)
print("écrit : \(args[2]) (\(out.width)×\(out.height))")

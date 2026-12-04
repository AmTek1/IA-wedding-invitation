// Peint les bords d'une aquarelle comme un lavis humide sur papier, directement
// dans l'image (PNG avec transparence) : rien n'est simulé en CSS.
//
// Ce que l'eau fait au pigment, et comment c'est reproduit ici :
// - contour organique : forme ovale large, déformée par un bruit fractal
//   « replié sur lui-même » (domain warping), jamais rectangulaire ni régulier ;
// - bords tantôt nets, tantôt diffus : la largeur de transition varie le long du bord ;
// - liseré de séchage : le pigment s'accumule au bord des zones nettes ;
// - diffusion par capillarité : fines ramifications dans le papier aux bords diffus ;
// - fleurs (auréoles) : zones éclaircies par un retour d'eau, cernées de pigment ;
// - granulation : le pigment se dépose dans le creux du grain du papier ;
// - concentration variable : marbrures de pigment près du bord.
// Le pigment est assombri ou éclairci selon une loi d'absorption (transmittance
// relative au papier élevée à une puissance), ce qui garde des couleurs naturelles.
//
// Utilisation :
//   swiftc -O tools/paint-edges.swift -o /tmp/paint-edges
//   /tmp/paint-edges <aquarelle.png> <sortie.png> [largeur=1638] [graine=2027] [taille=0.92] [forme=3.0] [ondulation=0.055] [lavis=0]
// Une autre graine donne un autre contour (utile pour ne pas répéter la même forme).
// Le résultat est ensuite réduit et encodé en AVIF (voir tools/optimize-images.sh).

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

// ---------- Réglages ----------
let seed: UInt64 = CommandLine.arguments.count > 4 ? UInt64(CommandLine.arguments[4])! : 2027
let paper: [Float] = [0xF7, 0xF4, 0xED].map { Float($0) / 255 } // --ivory du site
let reach: Float = CommandLine.arguments.count > 5 ? Float(CommandLine.arguments[5])! : 0.92        // taille de la forme peinte (1 = touche les bords de l'image)
let roundness: Float = CommandLine.arguments.count > 6 ? Float(CommandLine.arguments[6])! : 3.0     // 2 = ovale, plus grand = plus carré
let edgeWobble: Float = CommandLine.arguments.count > 7 ? Float(CommandLine.arguments[7])! : 0.055  // amplitude des grandes ondulations du contour
let softWidth: Float = 0.038   // largeur d'un bord diffus
let hardWidth: Float = 0.006   // largeur d'un bord net
let tideStrength: Float = 1.5  // liseré de séchage
let bloomStrength: Float = 0.5 // fleurs (retours d'eau)
let grainStrength: Float = 0.8
let dilution: Float = 0.75     // éclaircissement de la couleur près du bord
let fringe: Float = 0.22       // pigment diffusé au-delà des bords diffus
let fibers: Float = 0.45       // ramifications par capillarité
// Lavis au pied de l'image, dans les couleurs voisines (0 = aucun).
let snowWash: Float = CommandLine.arguments.count > 8 ? Float(CommandLine.arguments[8])! : 0

// ---------- Bruit de gradient (Perlin) ----------
var rng = seed
func next() -> UInt64 { rng &+= 0x9E3779B97F4A7C15; var z = rng
  z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9; z = (z ^ (z >> 27)) &* 0x94D049BB133111EB; return z ^ (z >> 31) }
var perm = Array(0..<256)
for i in stride(from: 255, to: 0, by: -1) { perm.swapAt(i, Int(next() % UInt64(i + 1))) }
perm += perm
let gx: [Float] = [1, -1, 1, -1, 1.414, -1.414, 0, 0], gy: [Float] = [1, 1, -1, -1, 0, 0, 1.414, -1.414]

@inline(__always) func fade(_ t: Float) -> Float { t * t * t * (t * (t * 6 - 15) + 10) }
@inline(__always) func noise(_ x: Float, _ y: Float) -> Float {
  let xf = floor(x), yf = floor(y)
  let xi = Int(xf) & 255, yi = Int(yf) & 255
  let x0 = x - xf, y0 = y - yf
  @inline(__always) func g(_ h: Int, _ dx: Float, _ dy: Float) -> Float { let k = h & 7; return gx[k] * dx + gy[k] * dy }
  let aa = perm[perm[xi] + yi], ab = perm[perm[xi] + yi + 1]
  let ba = perm[perm[xi + 1] + yi], bb = perm[perm[xi + 1] + yi + 1]
  let u = fade(x0), v = fade(y0)
  let a = g(aa, x0, y0) + u * (g(ba, x0 - 1, y0) - g(aa, x0, y0))
  let b = g(ab, x0, y0 - 1) + u * (g(bb, x0 - 1, y0 - 1) - g(ab, x0, y0 - 1))
  return (a + v * (b - a)) * 0.7
}
@inline(__always) func fbm(_ x: Float, _ y: Float, _ oct: Int) -> Float {
  var s: Float = 0, a: Float = 0.5, f: Float = 1
  for _ in 0..<oct { s += a * noise(x * f, y * f); a *= 0.5; f *= 2.03 }
  return s
}
// Même bruit, ramené à un écart-type d'environ 1 (mesuré : 0,123).
@inline(__always) func nf(_ x: Float, _ y: Float, _ oct: Int) -> Float { fbm(x, y, oct) / 0.123 }
@inline(__always) func smooth(_ a: Float, _ b: Float, _ x: Float) -> Float {
  let t = min(max((x - a) / (b - a), 0), 1); return t * t * (3 - 2 * t)
}
@inline(__always) func mix(_ a: Float, _ b: Float, _ t: Float) -> Float { a + (b - a) * t }

// ---------- Lecture ----------
let args = CommandLine.arguments
guard args.count >= 3 else { print("Usage : paint-edges <entrée> <sortie.png> [largeur] [graine]"); exit(1) }
let srcImg = CGImageSourceCreateImageAtIndex(
  CGImageSourceCreateWithURL(URL(fileURLWithPath: args[1]) as CFURL, nil)!, 0, nil)!
let W = args.count > 3 ? Int(args[3])! : 1638
let H = Int((Float(W) * Float(srcImg.height) / Float(srcImg.width)).rounded())
let space = CGColorSpace(name: CGColorSpace.sRGB)!
var px = [UInt8](repeating: 0, count: W * H * 4)
let ctx = CGContext(data: &px, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4,
                    space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.interpolationQuality = .high
ctx.draw(srcImg, in: CGRect(x: 0, y: 0, width: W, height: H))

// ---------- Couleurs voisines, pour le lavis de neige ----------
// Le lavis reprend les couleurs que l'illustration a juste à côté (buissons, allée,
// ombres de la neige) : moyenne très floue de l'image, où chaque pixel compte selon
// la quantité de pigment qu'il porte (le blanc de la neige ne dilue pas la teinte).
let gc = 24                                   // taille d'une case, en pixels
let gW = (W + gc - 1) / gc, gH = (H + gc - 1) / gc
var tint = [Float](repeating: 0, count: gW * gH * 4) // r, g, b, poids
if CommandLine.arguments.count > 8 {
  for y in 0..<H { for x in 0..<W {
    let i = (y * W + x) * 4
    let a0 = Float(px[i + 3]) / 255
    guard a0 > 0.5 else { continue }
    let r = Float(px[i]) / 255 / a0, g = Float(px[i + 1]) / 255 / a0, b = Float(px[i + 2]) / 255 / a0
    let lum = 0.2126 * r + 0.7152 * g + 0.0722 * b
    let mx = max(r, g, b), mn = min(r, g, b)
    let w = 0.5 * max(0, 0.93 - lum) + 1.4 * (mx > 0 ? (mx - mn) / mx : 0)
    let k = ((y / gc) * gW + x / gc) * 4
    tint[k] += r * w; tint[k + 1] += g * w; tint[k + 2] += b * w; tint[k + 3] += w
  } }
  for _ in 0..<6 { // flou large : la couleur « coule » vers le bas et les côtés
    var n = tint
    for gy in 0..<gH { for gx in 0..<gW {
      var acc: [Float] = [0, 0, 0, 0]
      for dy in -1...1 { for dx in -1...1 {
        let x = min(max(gx + dx, 0), gW - 1), y = min(max(gy + dy, 0), gH - 1)
        for c in 0..<4 { acc[c] += tint[(y * gW + x) * 4 + c] }
      } }
      for c in 0..<4 { n[(gy * gW + gx) * 4 + c] = acc[c] / 9 }
    } }
    tint = n
  }
}
@inline(__always) func tintAt(_ x: Int, _ y: Int) -> [Float] {
  let fx = min(max(Float(x) / Float(gc) - 0.5, 0), Float(gW - 1))
  let fy = min(max(Float(y) / Float(gc) - 0.5, 0), Float(gH - 1))
  let x0 = Int(fx), y0 = Int(fy), x1 = min(x0 + 1, gW - 1), y1 = min(y0 + 1, gH - 1)
  let tx = fx - Float(x0), ty = fy - Float(y0)
  var v: [Float] = [0, 0, 0, 0]
  for c in 0..<4 {
    let t = tint[(y0 * gW + x0) * 4 + c] * (1 - tx) + tint[(y0 * gW + x1) * 4 + c] * tx
    let b = tint[(y1 * gW + x0) * 4 + c] * (1 - tx) + tint[(y1 * gW + x1) * 4 + c] * tx
    v[c] = t * (1 - ty) + b * ty
  }
  let w = max(v[3], 1e-5)
  // Le mélange de teintes voisines ternit (vert + rouge = gris) : on lui rend
  // sa couleur, comme un pigment pur dilué dans l'eau.
  let m = (0..<3).map { v[$0] / w }
  let l = 0.2126 * m[0] + 0.7152 * m[1] + 0.0722 * m[2]
  // Transmittance du pigment par rapport au papier.
  return (0..<3).map { min(max((l + 1.9 * (m[$0] - l)) / paper[$0], 0.2), 1) }
}

// ---------- Peinture ----------
let aspect = Float(H) / Float(W)
let t0 = Date()
let buf = UnsafeMutablePointer<UInt8>.allocate(capacity: px.count)
buf.initialize(from: px, count: px.count)
DispatchQueue.concurrentPerform(iterations: H) { y in
  let Y = Float(y) / Float(W)
  for x in 0..<W {
    let X = Float(x) / Float(W)
    // Distance « ovale » au centre, 1 sur le bord de l'image.
    let u = abs((X - 0.5) / 0.5), v = abs((Y - aspect / 2) / (aspect / 2))
    let r = pow(pow(u, roundness) + pow(v, roundness), 1 / roundness)
    // Cœur de l'image : seuls les blancs sont ramenés au ton du papier (plus de halo blanc).
    let interior = r < reach - 0.3

    var D: Float = 1, k: Float = 0
    if !interior {
      // Contour : bruit fractal déformé par lui-même → formes organiques, jamais régulières.
      let wX = X + 0.035 * nf(X * 2.2 + 1.7, Y * 2.2 + 9.2, 4)
      let wY = Y + 0.035 * nf(X * 2.2 + 8.3, Y * 2.2 + 2.8, 4)
      let e = (reach - r) + edgeWobble * nf(wX * 3.2, wY * 3.2, 6)
        + 0.014 * nf(X * 15 + 3, Y * 15 + 7, 3) + 0.0035 * nf(X * 120, Y * 120, 2)

      // Bord net ou diffus selon l'endroit.
      let hard = smooth(-0.7, 0.9, nf(X * 1.7 + 30, Y * 1.7 + 30, 3))
      let width = mix(softWidth, hardWidth, hard)
      D = smooth(-width * 0.25, width, e)

      // Pigment diffusé dans le papier au-delà d'un bord diffus, et ramifications.
      if e < 0 {
        let soft = 1 - hard
        let ridge = 1 - abs(nf(wX * 34 + 5, wY * 34 + 9, 4)) / 2.2
        let fiber = pow(max(ridge, 0), 7)
        D = max(D, soft * exp(e / 0.010) * fringe, soft * exp(e / 0.028) * fiber * fibers)
      }

      // Granulation : grain du papier où le pigment se dépose.
      let grain = nf(X * 310 + 13, Y * 310 + 17, 2) + 0.5 * nf(X * 85 + 2, Y * 85 + 4, 2)
      let speck = smooth(-0.9, 1.1, grain)
      let edgeZone = 1 - smooth(0, 0.09, e)
      D = max(0, D - (1 - speck) * D * (1 - D) * 1.4)

      // Densité de pigment (k > 0 : plus soutenu, k < 0 : éclairci).
      // Dilution : en approchant du bord, la couleur se fait lavis clair, sur une
      // largeur qui varie (large aux bords diffus, étroite aux bords nets).
      let dilWidth = mix(0.17, 0.05, hard) * min(max(0.75 + 0.3 * nf(X * 4 + 21, Y * 4 + 21, 3), 0.35), 1.4)
      let dil = 1 - smooth(-0.01, dilWidth, e)
      k -= dilution * dil
      // Liseré de séchage, surtout sur les bords nets, d'intensité variable.
      let tideAt = width * 0.55 + 0.002
      let tide = exp(-pow((e - tideAt) / 0.0045, 2)) * pow(hard, 1.2)
        * min(max(0.6 + 0.45 * nf(X * 6 + 50, Y * 6 + 50, 3), 0), 1.4)
      k += tideStrength * tide
      // Marbrures de concentration près du bord.
      k += 0.07 * nf(X * 10 + 70, Y * 10 + 70, 4) * edgeZone
      // Fleurs : retours d'eau éclaircis, cernés de pigment, ici et là seulement.
      let zone = smooth(0.012, 0.04, e) * (1 - smooth(0.1, 0.2, e))
      if zone > 0 {
        let presence = smooth(0.2, 1.3, nf(X * 2.4 + 90, Y * 2.4 + 90, 3))
        let bf = nf(wX * 7 + 11, wY * 7 + 11, 5)
        let bloom = smooth(0.9, 1.4, bf) * zone * presence
        let rim = exp(-pow((bf - 1.15) / 0.12, 2)) * zone * presence
        k += bloomStrength * (rim * 0.9 - bloom * 0.8)
      }
      // Le pigment granule davantage près des bords.
      k += grainStrength * (speck - 0.5) * max(edgeZone, dil)

      // Jamais de coupure nette sur le bord de l'image.
      let border = Float(min(min(x, W - 1 - x), min(y, H - 1 - y))) / Float(W)
      D *= smooth(0, 0.012, border)
    }

    let i = (y * W + x) * 4
    let a0 = Float(buf[i + 3]) / 255
    guard a0 > 0 else { continue }
    var out: (Float, Float, Float) = (0, 0, 0)
    for c in 0..<3 {
      let col = Float(buf[i + c]) / 255 / a0
      let t = min(max(col / paper[c], 0.002), 1)
      let v = paper[c] * pow(t, max(1 + k, 0.15))
      if c == 0 { out.0 = v } else if c == 1 { out.1 = v } else { out.2 = v }
    }
    var a = D * a0

    // Lavis de neige : un glacis dans les couleurs voisines, posé mouillé, qui prolonge le sol vers le bas
    // comme le ciel prolonge l'image en haut à droite. Contour en nuage, pigment
    // accumulé au bord, réserves de papier, granulation, et le jardin dessous reste lisible.
    if snowWash > 0 && Y > 0.9 {
      let u = (X - 0.5) / 0.43
      let cy: Float = 1.135 - 0.07 * u * u          // remonte sur les côtés, sous les buissons
      let v = (Y - cy) / 0.095
      let wX = X + 0.05 * nf(X * 2.6 + 40, Y * 2.6 + 41, 4)
      let wY = Y + 0.05 * nf(X * 2.6 + 42, Y * 2.6 + 43, 4)
      let rw = pow(pow(abs(u), 2.4) + pow(abs(v), 2.4), 1 / 2.4)
      let ew = (1 - rw) + 0.22 * nf(wX * 3.4 + 60, wY * 3.4 + 61, 5) + 0.05 * nf(X * 16 + 62, Y * 16 + 63, 3)
        + 0.012 * nf(X * 110 + 64, Y * 110 + 65, 2)
      if ew > -0.25 {
        let hardW = smooth(-0.6, 0.9, nf(X * 2.1 + 70, Y * 2.1 + 71, 3))
        let ww = mix(0.16, 0.025, hardW)
        var rho = smooth(-ww * 0.2, ww, ew)
        // Bord diffus : le pigment file dans le papier (capillarité).
        if ew < 0 {
          let ridge = 1 - abs(nf(wX * 30 + 72, wY * 30 + 73, 4)) / 2.2
          rho = max(rho, (1 - hardW) * exp(ew / 0.05) * pow(max(ridge, 0), 6) * 0.5)
        }
        // Densité nuageuse, avec des réserves de papier comme dans le ciel.
        let cloud = 0.42 + 0.22 * nf(wX * 5 + 74, wY * 5 + 75, 5)
        let holes = smooth(-0.9, 0.3, nf(wX * 3.6 + 76, wY * 3.6 + 77, 4))
        var dens = rho * min(max(cloud, 0.05), 1) * mix(0.25, 1, holes)
        // Liseré de séchage : pigment accumulé le long du bord, plus marqué aux bords nets.
        let tideW = ww * 0.5 + 0.01
        dens += 0.55 * exp(-pow((ew - tideW) / 0.022, 2)) * (0.35 + 0.65 * hardW)
          * min(max(0.7 + 0.4 * nf(X * 7 + 78, Y * 7 + 79, 3), 0), 1.4)
        // Granulation.
        let grain = nf(X * 300 + 80, Y * 300 + 81, 2) + 0.5 * nf(X * 80 + 82, Y * 80 + 83, 2)
        dens *= 0.8 + 0.4 * smooth(-1, 1, grain)
        dens *= snowWash
        // Jamais de coupure sur le bord de l'image.
        let edgeDist = Float(min(min(x, W - 1 - x), H - 1 - y)) / Float(W)
        dens *= smooth(0.004, 0.05, edgeDist)
        if dens > 0.002 {
          // Couleur vue sur le papier, puis glacis par-dessus (absorption).
          var vis: [Float] = [out.0 * a + paper[0] * (1 - a), out.1 * a + paper[1] * (1 - a), out.2 * a + paper[2] * (1 - a)]
          let pig = tintAt(x, y)
          for c in 0..<3 { vis[c] *= pow(pig[c], dens) }
          // Opacité minimale pour obtenir cette couleur sur le papier du site.
          var need = a
          for c in 0..<3 { need = max(need, (paper[c] - vis[c]) / paper[c]) }
          need = min(need, 1)
          if need > 1e-4 {
            let col = (0..<3).map { min(max(paper[$0] + (vis[$0] - paper[$0]) / need, 0), 1) }
            out = (col[0], col[1], col[2]); a = need
          }
        }
      }
    }

    buf[i] = UInt8(min(out.0 * a * 255 + 0.5, 255))
    buf[i + 1] = UInt8(min(out.1 * a * 255 + 0.5, 255))
    buf[i + 2] = UInt8(min(out.2 * a * 255 + 0.5, 255))
    buf[i + 3] = UInt8(min(a * 255 + 0.5, 255))
  }
}

let img = CGContext(data: buf, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4,
                    space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.makeImage()!
let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: args[2]) as CFURL,
                                           UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, img, nil)
CGImageDestinationFinalize(dest)
print(String(format: "%d×%d peint en %.1f s → %@", W, H, Date().timeIntervalSince(t0), args[2]))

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
// Utilisation :
//   swiftc -O tools/illustration-alpha.swift -o /tmp/illu-alpha
//   /tmp/illu-alpha <entrée> <sortie.png>

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let knee: Float = 0.035    // sous cette opacité : grain du papier et bruit de compression, effacés
let kneeSoft: Float = 0.02
let margin = 12            // marge gardée autour du dessin après recadrage (px)

let args = CommandLine.arguments
guard args.count == 3 else { print("Usage : illu-alpha <entrée> <sortie.png>"); exit(1) }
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

// 2. Pigment sur papier.
var minX = w, minY = h, maxX = 0, maxY = 0
for y in 0..<h { for x in 0..<w {
  let i = (y * w + x) * 4
  var c = (0..<3).map { Float(px[i + $0]) / 255 }
  var alpha: Float = 0
  for k in 0..<3 where c[k] < paper[k] { alpha = max(alpha, (paper[k] - c[k]) / paper[k]) }
  if alpha > 1e-4 { for k in 0..<3 { c[k] = min(max((c[k] - paper[k]) / alpha + paper[k], 0), 1) } }
  alpha *= smoothstep(knee - kneeSoft, knee + kneeSoft, alpha)
  for k in 0..<3 { px[i + k] = UInt8(min(c[k] * alpha * 255 + 0.5, 255)) }
  px[i + 3] = UInt8(min(alpha * 255 + 0.5, 255))
  if alpha > 0.06 { minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y) }
} }

// 3. Recadrage au plus près du dessin.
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

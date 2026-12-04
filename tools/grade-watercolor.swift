// Harmonise une aquarelle avec la palette du site, sans retouche locale :
// - désature surtout les bleus (ciel) pour tendre vers le gris perle ;
// - désature légèrement le reste ;
// - réchauffe très légèrement l'ensemble (papier ivoire).
//
// Utilisation : swift tools/grade-watercolor.swift <entrée.png> <sortie.png>
// L'original n'est jamais modifié.

import CoreImage
import Foundation
import ImageIO
import UniformTypeIdentifiers

// Réglages (0 = aucun effet)
let blueDesaturation: Float = 0.38   // part de saturation retirée aux bleus
let globalDesaturation: Float = 0.06 // part retirée à toutes les couleurs
let warmth: Float = 0.012            // léger décalage vers le chaud (rouge +, bleu -)

let args = CommandLine.arguments
guard args.count == 3 else {
  FileHandle.standardError.write("Usage : swift grade-watercolor.swift <entrée> <sortie>\n".data(using: .utf8)!)
  exit(1)
}
let inURL = URL(fileURLWithPath: args[1])
let outURL = URL(fileURLWithPath: args[2])

func rgbToHsv(_ r: Float, _ g: Float, _ b: Float) -> (Float, Float, Float) {
  let mx = max(r, g, b), mn = min(r, g, b), d = mx - mn
  var h: Float = 0
  if d > 0 {
    if mx == r { h = ((g - b) / d).truncatingRemainder(dividingBy: 6) }
    else if mx == g { h = (b - r) / d + 2 }
    else { h = (r - g) / d + 4 }
    h *= 60
    if h < 0 { h += 360 }
  }
  return (h, mx == 0 ? 0 : d / mx, mx)
}

func hsvToRgb(_ h: Float, _ s: Float, _ v: Float) -> (Float, Float, Float) {
  let c = v * s, x = c * (1 - abs((h / 60).truncatingRemainder(dividingBy: 2) - 1)), m = v - c
  let (r, g, b): (Float, Float, Float)
  switch h {
  case ..<60: (r, g, b) = (c, x, 0)
  case ..<120: (r, g, b) = (x, c, 0)
  case ..<180: (r, g, b) = (0, c, x)
  case ..<240: (r, g, b) = (0, x, c)
  case ..<300: (r, g, b) = (x, 0, c)
  default: (r, g, b) = (c, 0, x)
  }
  return (r + m, g + m, b + m)
}

// Poids « bleu » : 1 au cœur des bleus (205°), 0 hors de 170–250°.
func blueWeight(_ h: Float) -> Float {
  let d = abs(h - 210)
  if d >= 40 { return 0 }
  return 0.5 * (1 + cos(Float.pi * d / 40))
}

// Table de correspondance 3D (64³) appliquée par Core Image.
let size = 64
var cube = [Float](repeating: 0, count: size * size * size * 4)
var i = 0
for bi in 0..<size {
  for gi in 0..<size {
    for ri in 0..<size {
      let r = Float(ri) / Float(size - 1)
      let g = Float(gi) / Float(size - 1)
      let b = Float(bi) / Float(size - 1)
      var (h, s, v) = rgbToHsv(r, g, b)
      s *= (1 - globalDesaturation) * (1 - blueDesaturation * blueWeight(h))
      var (nr, ng, nb) = hsvToRgb(h, s, v)
      nr = min(1, nr + warmth)
      nb = max(0, nb - warmth)
      cube[i] = nr; cube[i + 1] = ng; cube[i + 2] = nb; cube[i + 3] = 1
      i += 4
    }
  }
}

guard let input = CIImage(contentsOf: inURL) else {
  FileHandle.standardError.write("Impossible de lire \(inURL.path)\n".data(using: .utf8)!)
  exit(1)
}
let filter = CIFilter(name: "CIColorCubeWithColorSpace")!
filter.setValue(input, forKey: kCIInputImageKey)
filter.setValue(size, forKey: "inputCubeDimension")
filter.setValue(cube.withUnsafeBufferPointer { Data(buffer: $0) }, forKey: "inputCubeData")
filter.setValue(CGColorSpace(name: CGColorSpace.sRGB)!, forKey: "inputColorSpace")

let context = CIContext()
let srgb = CGColorSpace(name: CGColorSpace.sRGB)!
guard let output = filter.outputImage,
      let cg = context.createCGImage(output, from: input.extent, format: .RGBA8, colorSpace: srgb),
      let dest = CGImageDestinationCreateWithURL(outURL as CFURL, UTType.png.identifier as CFString, 1, nil)
else {
  FileHandle.standardError.write("Échec du traitement\n".data(using: .utf8)!)
  exit(1)
}
CGImageDestinationAddImage(dest, cg, nil)
guard CGImageDestinationFinalize(dest) else { exit(1) }
print("OK → \(outURL.path)")

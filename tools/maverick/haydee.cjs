// Run from the repo root with Node.js. Install pngjs@7 in a temporary
// directory and set NODE_PATH to that directory's node_modules.
const fs = require('node:fs')
const { PNG } = require('pngjs')
const { inflateSync } = require('node:zlib')
const input = 'modular_zubbers/code/modules/silicons/borgs/sprites/curverobot_'
const output = 'modular_~maverick/code/modules/silicons/borgs/sprites'

function read(name) {
    const file = fs.readFileSync(input + name + '.dmi')
    const image = PNG.sync.read(file)
    if (image.width !== 128 || image.height !== 128) throw Error('Unexpected sheet size')
    for (let at = 8; at < file.length;) {
        const end = at + 12 + file.readUInt32BE(at)
        if (file.toString('ascii', at + 4, at + 8) === 'zTXt' &&
            file.toString('ascii', at + 8, at + 19) === 'Description') {
            const metadata = file.subarray(at, end)
            const description = inflateSync(metadata.subarray(21, -4)).toString()
            if (!description.includes('width = 32') || !description.includes('height = 32') ||
                description.match(/dirs = 4/g)?.length !== 4) throw Error('Unexpected DMI layout')
            return { pixels: Array.from(image.data), metadata }
        }
        at = end
    }
    throw Error('No DMI description')
}

const palettes = {
  "tarkon": ["383344", "b35e32", "53adff"],
  "security": [
    "525968",
    "e73842",
    "ffd764"
  ],
  "bluesec": [
    "344671",
    "569aff",
    "ffbe45"
  ],
  "ninja": [
    "484f57",
    "199542",
    "75ff41"
  ],
  "cargo": [
    "dc8937",
    "555e6b",
    "ffe284"
  ],
  "centcom": [
    "305c49",
    "d8b460",
    "82ffb4"
  ],
  "clown": [
    "ef4777",
    "ffe366",
    "64faff"
  ]
}

// Medical's hands replace the drill and tools. The side views overlap the hips.
// Keep the leg shading dark where the original tools obscured the suit.
function normalHands(body, medical, color) {
    for (let y = 14; y <= 24; y++) {
        for (let x = 0; x < 128; x++) {
            const i = (128 * y + x) * 4
            const local = x % 32
            const dir = x >> 5
            const arm = dir < 2
                ? local < (y <= 16 ? 9 : 8) || local > (y <= 16 ? 21 : 22)
                : dir === 2 ? local >= 10 && local <= 18 && y <= 22
                            : local >= 12 && local <= 21 && y <= 22
            // Stray sparks on the left hip and in the west-facing view.
            if (!arm && !(y >= 17 && body[i] > 230 && body[i + 3])) continue
            const [r, g, b, alpha] = medical.slice(i, i + 4)
            if (alpha && r - g > 15) {
                const v = Math.round(r * 0.28)
                body.splice(i, 4, v, v, v, 255)
            } else if (alpha && r > 60) {
                body.splice(i, 4, ...color.map(v => Math.round(v * r / 255)), 255)
            } else {
                body.splice(i, 4, r, g, b, alpha)
            }
        }
    }
}

function recolor(role, source, medical) {
    const pixels = source.slice()
    const [body, helmet, optics] = palettes[role].map(hex => hex.match(/../g).map(v => parseInt(v, 16)))
    // The first row holds four 32x32 directions. Leave all three cover rows alone.
    for (let i = 0; i < 128 * 32 * 4; i += 4) {
        const [r, g, b, alpha] = pixels.slice(i, i + 4)
        if (!alpha || r - g < 15 || r - b < 20) continue
        const y = i >> 9
        const x = (i >> 2) % 128
        const dir = x >> 5
        const eye = y <= 5 && dir > 0 && (r > 220 || (dir === 1 && y >= 2 && r > 58 && g < 45))
        const head = y <= 5 && x % 32 >= 12 && x % 32 <= 20
        if (!eye && r > 210) continue
        const shade = r / (eye ? 255 : 152)
        const zone = eye ? optics : head ? helmet : body
        for (let k = 0; k < 3; k++) pixels[i + k] = Math.min(255, Math.round(zone[k] * shade))
    }
    if (['cargo', 'tarkon', 'clown'].includes(role)) normalHands(pixels, medical, body)
    return pixels
}

const source = read('syndie')
const medical = read('med')
fs.mkdirSync(output, { recursive: true })
for (const role of Object.keys(palettes)) {
    const pixels = recolor(role, source.pixels, medical.pixels)
    const data = Buffer.from(pixels)
    const png = PNG.sync.write({ width: 128, height: 128, data })
    // Keep the original state names, directions and cover overlays.
    const file = Buffer.concat([png.subarray(0, 33), source.metadata, png.subarray(33)])
    if (!PNG.sync.read(file).data.equals(data)) throw Error(role + ' failed round trip')
    fs.writeFileSync(output + '/haydee_' + role + '.dmi', file)
}

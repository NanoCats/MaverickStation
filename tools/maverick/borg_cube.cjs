// Run from the repository root with Node.js and pngjs@7 as for haydee.cjs.
const fs = require('node:fs')
const { PNG } = require('pngjs')
const { inflateSync, deflateSync } = require('node:zlib')

function frames(path, name) {
    const file = fs.readFileSync(path)
    const sheet = PNG.sync.read(file)
    for (let at = 8; at < file.length;) {
        const end = at + 12 + file.readUInt32BE(at)
        if (file.toString('ascii', at + 4, at + 19) === 'zTXtDescription') {
            const desc = inflateSync(file.subarray(at + 21, end - 4)).toString()
            if (!desc.includes('width = 32') || !desc.includes('height = 32')) throw Error('Unexpected tile size')
            let tile = 0
            for (const m of desc.matchAll(/state = "([^"]*)"\s+dirs = (\d+)\s+frames = (\d+)/g)) {
                if (m[1] === name) {
                    const columns = sheet.width / 32
                    if (+m[2] !== 1) throw Error('Unexpected directions')
                    return Array.from({length: +m[3]}, (_, n) => {
                        const x = (tile + n) % columns * 32
                        const y = Math.floor((tile + n) / columns) * 32
                        return Array.from({length: 1024}, (_, i) => {
                            const offset = 4 * ((y + (i >> 5)) * sheet.width + x + i % 32)
                            return Array.from(sheet.data.subarray(offset, offset + 4))
                        })
                    })
                }
                tile += Number(m[2]) * Number(m[3])
            }
        }
        at = end
    }
    throw Error('Missing state ' + name)
}

const [cube] = frames('icons/obj/mining_zones/artefacts.dmi', 'prison_cube')
const occupied = frames('icons/obj/devices/assemblies.dmi', 'posibrain-occupied')
if (occupied.length !== 20) throw Error('Expected a two-second loop')
const lights = new Map([[255, [255,255,255,255]], [253, [128,245,255,255]], [149, [28,173,255,255]], [111, [8,112,241,255]]])
function writeCube(file, casing, seams) {
    const image = new PNG({width: 160, height: 128})
    occupied.forEach((frame, n) => cube.forEach(([r,g,b,a], i) => {
        if (!a) return
        const seam = g - b > 15
        const shade = seam ? (r - 80) / 44 : Math.max(0, (r - 76) / 51)
        const [low, high] = seam ? seams : casing
        const pixel = frame[i].join() === occupied[0][i].join()
            ? [...low.map((v,k) => Math.round(v + (high[k] - v) * shade)), a]
            : lights.get(frame[i][1])
        const x = n % 5 * 32 + i % 32
        const y = Math.floor(n / 5) * 32 + (i >> 5)
        image.data.set(pixel, 4 * (y * image.width + x))
    }))

    const description = `# BEGIN DMI
version = 4.0
	width = 32
	height = 32
state = "borg_cube"
	dirs = 1
	frames = 20
	delay = 1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1
# END DMI
`
    const payload = Buffer.concat([Buffer.from('zTXtDescription\0\0'), deflateSync(description)])
    const chunk = Buffer.alloc(payload.length + 8)
    chunk.writeUInt32BE(payload.length - 4)
    payload.copy(chunk, 4)
    let crc = -1
    for (const byte of payload) {
        crc ^= byte
        for (let i = 0; i < 8; i++) crc = (crc >>> 1) ^ ((crc & 1) ? 0xedb88320 : 0)
    }
    chunk.writeUInt32BE(~crc >>> 0, chunk.length - 4)
    const png = PNG.sync.write(image)
    const output = `modular_~maverick/icons/obj/object_tf/${file}.dmi`
    fs.writeFileSync(output, Buffer.concat([png.subarray(0, 33), chunk, png.subarray(33)]))
    frames(output, 'borg_cube').forEach((frame,n) => frame.forEach((pixel,i) => {
        const start = 4 * ((Math.floor(n / 5) * 32 + (i >> 5)) * 160 + n % 5 * 32 + i % 32)
        if (pixel.join() !== image.data.subarray(start, start + 4).join()) throw Error('DMI mismatch')
    }))
}

writeCube('borg_cube', [[11,16,29], [58,105,174]], [[0,201,255], [130,251,255]])
writeCube('borg_cube_admin', [[1,1,3], [28,30,38]], [[0,120,255], [94,243,255]])

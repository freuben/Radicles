// EXPLORE (throwaway, UNTESTED: Open Stage Control was not installed): the
// custom module for client-osc.json. RadFeed sends one message per kind for
// all strips; Open Stage Control's widgets each want their own address, so
// this splits them up, and turns the widgets' moves into typed commands.
// Start Open Stage Control with:  --load client-osc.json --custom-module client-osc-module.js --osc-port 7000
const SC = ['127.0.0.1', 57120]  // where Radicles (sclang) listens
const MY_PORT = 7000               // must be the --osc-port above: the feed replies there
const N = 8                        // strips in the session file
let addrs = []                     // "t 1", "b 1", "m" per strip, from /radicles/strips

function hello() { send(SC[0], SC[1], '/radicles/hello', {type: 'i', value: MY_PORT}) }

module.exports = {
    init() { hello(); setInterval(hello, 5000) },

    oscInFilter(data) {
        const {address, args} = data, v = args.map(a => a.value)
        if (address === '/radicles/strips') {
            const n = v[0]; addrs = []
            for (let i = 0; i < N; i++) {
                const on = i < n
                receive('/EDIT', 'strip_' + (i + 1), JSON.stringify({visible: on}))
                if (!on) continue
                const [name, kind, addr, lo, hi] = v.slice(1 + i * 5, 6 + i * 5)
                addrs[i] = addr
                receive('/strip/' + (i + 1) + '/name', name)
                receive('/EDIT', 'vol_' + (i + 1), JSON.stringify({range: {min: lo, max: hi}}))
                if (kind === 'master') receive('/EDIT', 'solo_' + (i + 1), JSON.stringify({visible: false}))
            }
            return
        }
        if (address === '/radicles/state') {
            for (let i = 0; i < addrs.length; i++) {
                const [vol, mute, solo] = v.slice(i * 3, i * 3 + 3)
                if (typeof vol === 'number') receive('/strip/' + (i + 1) + '/vol', vol)
                receive('/strip/' + (i + 1) + '/mute', mute)
                receive('/strip/' + (i + 1) + '/solo', solo)
            }
            return
        }
        if (address === '/radicles/meters') {
            v.forEach((db, i) => receive('/strip/' + (i + 1) + '/meter', db))
            return
        }
        return  // nothing else is shown
    },

    oscOutFilter(data) {
        const m = data.address.match(/^\/strip\/(\d+)\/(vol|mute|solo)$/)
        if (!m) return data
        const addr = addrs[m[1] - 1], val = data.args[0].value
        if (!addr) return
        const text = m[2] === 'vol' ? 'vol ' + addr + ' ' + Math.round(val * 2) / 2
            : (val ? '' : 'un') + m[2] + ' ' + addr
        send(SC[0], SC[1], '/radicles/cmd', {type: 's', value: text})
        return  // the widget's own message is not sent
    }
}

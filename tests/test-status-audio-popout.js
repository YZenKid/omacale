// node tests/test-status-audio-popout.js -- hovering a connected headset icon
// opens the existing audio popout (output and mic defaults). Clicking it must
// no longer open Settings; the Bluetooth indicator and popout stay intact.
const fs = require("fs"), path = require("path"), assert = require("assert")
const root = path.join(__dirname, "..")
const src = fs.readFileSync(path.join(root, "modules/bar/entries/StatusRun.qml"), "utf8")
const popout = fs.readFileSync(path.join(root, "modules/bar/PopoutContent.qml"), "utf8")
let failed = 0
function test(name, fn) {
  try { fn(); console.log("  PASS", name) } catch (e) { failed++; console.log("  FAIL", name, "\n   ", e.message) }
}
function slice(from, to, source) {
  const text = source || src
  const i = text.indexOf(from)
  assert.ok(i >= 0, `missing ${from}`)
  const j = to ? text.indexOf(to, i + from.length) : text.length
  assert.ok(j > i, `missing ${to}`)
  return text.slice(i, j)
}

test("no click-to-Settings remains on the headset icon or in bar focus", () => {
  assert.doesNotMatch(src, /bar\.host\.toggle\("settings", "audio"\)/)
  assert.doesNotMatch(src, /openPopoutKeys\("audio"\)[\s\S]{0,40}toggle\("settings"/)
})

test("the Bluetooth run keeps its indicator, pulse and popout", () => {
  const bt = slice("property Component c_bluetooth", "property Component c_battery")
  assert.match(bt, /readonly property string popout: "bluetooth"/)
  assert.match(bt, /readonly property bool want: run\.on\("bluetooth"\)/)
  assert.match(bt, /text: Sys\.bluetoothIcon\(modelData\.icon\)/)
  assert.match(bt, /SequentialAnimation on opacity/)
})

test("the headset icon owns the audio popout", () => {
  const bt = slice("property Component c_bluetooth", "property Component c_battery")
  const delegate = slice("required property var modelData", "SequentialAnimation on opacity", bt)
  assert.match(delegate, /readonly property bool audioShortcut: text === "headphones"/)
  assert.match(delegate, /readonly property string popout: audioShortcut \? "audio" : ""/)
  assert.doesNotMatch(delegate, /MouseArea/)
})

test("hover prefers a nested device popout over its parent's", () => {
  const at = slice("function popoutAt(a)", "function popoutCenterFor(name)")
  assert.match(at, /child\.popout/)
  assert.match(at, /child\.mapToItem\(statusCol/)
  assert.match(at, /name: child\.popout/)
  assert.match(at, /bar\.alen\(child\)/)
})

test("the popout opens beside the headset and joins the status popouts", () => {
  const centre = slice("function popoutCenterFor(name)", "function statusPopouts()")
  const list = slice("function statusPopouts()", "}")
  assert.match(centre, /child\.popout === name/)
  assert.match(list, /child\.popout/)
})

test("the audio popout uses the Bluetooth/Wireless header, rows and pill buttons", () => {
  const audio = slice("id: audio", "// ---------------------------------------------------------- bluetooth", popout)
  assert.match(audio, /PopoutHeader \{/)
  assert.match(audio, /title: "Audio"/)
  assert.match(audio, /subtitle:/)
  assert.match(audio, /ConnectionList \{/)
  assert.match(audio, /delegate: ConnectionRow \{/)
  assert.match(audio, /ButtonRow \{/)
  assert.match(audio, /IconTextButton \{/)
  assert.doesNotMatch(audio, /component Radio/)
})

test("device rows mark the real default and set it through AudioService", () => {
  const audio = slice("id: audio", "// ---------------------------------------------------------- bluetooth", popout)
  assert.match(audio, /text: "Output device"/)
  assert.match(audio, /text: "Input device"/)
  assert.match(audio, /a === sink \? -1 : b === sink \? 1 : 0/)
  assert.match(audio, /a === source \? -1 : b === source \? 1 : 0/)
  assert.match(audio, /readonly property bool current: Pipewire\.defaultAudioSink === modelData/)
  assert.match(audio, /readonly property bool current: Pipewire\.defaultAudioSource === modelData/)
  assert.match(audio, /active: current/)
  assert.match(audio, /StateLayer \{/)
  assert.match(audio, /parent: outRow/)
  assert.match(audio, /parent: inRow/)
  assert.match(audio, /AudioService\.setAudioSink\(outRow\.modelData\)/)
  assert.match(audio, /AudioService\.setAudioSource\(inRow\.modelData\)/)
})

test("volume and mute stay usable, and the status line uses real counts", () => {
  const audio = slice("id: audio", "// ---------------------------------------------------------- bluetooth", popout)
  assert.match(audio, /MSlider \{/)
  assert.match(audio, /onMoved: v =>/)
  assert.match(audio, /AudioService\.setMuted\(/)
  assert.match(audio, /outputs\.length/)
  assert.match(audio, /inputs\.length/)
})

test("bar focus opens the popout, not Settings", () => {
  const nav = slice("function navStops()", "function popoutAt(a)")
  assert.match(nav, /child\.audioShortcut/)
  assert.match(nav, /openPopoutKeys\("audio"\)/)
})

console.log(failed ? `${failed} failed` : "all passed")
process.exit(failed ? 1 : 0)

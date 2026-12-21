const assert = require("assert")
const fs = require("fs")
const vm = require("vm")
const context = {}
vm.runInNewContext(fs.readFileSync("core/PowerProfiles.js", "utf8").replace(/^\.pragma library\s*/, ""), context)

const config = {
  batteryStrategy: "low-override", batterySaverBelow: 30, batteryPerformanceAbove: 80,
  batteryLowProfile: "power-saver", batteryMiddleProfile: "balanced",
  batteryHighProfile: "performance", onCharger: "performance"
}
assert.strictEqual(context.selectProfile(config, false, 20), "performance")
assert.strictEqual(context.selectProfile(config, true, 29), "power-saver")
assert.strictEqual(context.selectProfile(config, true, 30), "balanced")
assert.strictEqual(context.selectProfile(config, true, 90), "balanced")
config.batteryStrategy = "single"
assert.strictEqual(context.selectProfile(config, true, 10), "balanced")
config.batteryStrategy = "three-zone"
assert.strictEqual(context.selectProfile(config, true, 80), "balanced")
assert.strictEqual(context.selectProfile(config, true, 81), "performance")
assert.strictEqual(context.selectProfile(config, true, NaN), null)
config.batterySaverBelow = 85
assert.strictEqual(context.selectProfile(config, true, 84), "power-saver")
assert.strictEqual(context.selectProfile(config, true, 85), "performance")
console.log("power profile selection passed")

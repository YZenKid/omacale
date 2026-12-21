pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "../core/PowerProfiles.js" as Rules
import ".."

QtObject {
  id: root
  readonly property var cfg: Config.o.power.autoProfile
  readonly property bool running: true
  readonly property var battery: UPower.displayDevice
  readonly property bool batteryReady: battery && battery.ready && battery.isLaptopBattery
  readonly property real percentage: batteryReady ? battery.percentage * 100 : NaN
  readonly property string desired: {
    if (!Config.loaded || !cfg.enabled || !batteryReady) return ""
    return Rules.selectProfile(cfg, UPower.onBattery, percentage) || ""
  }
  readonly property string source: UPower.onBattery ? "battery" : "ac"
  property string pendingKey: ""
  property string appliedKey: ""

  function schedule() {
    if (!desired) { delay.stop(); pendingKey = ""; appliedKey = ""; return }
    pendingKey = source + ":" + desired
    if (pendingKey !== appliedKey) delay.restart()
  }

  onDesiredChanged: schedule()
  onSourceChanged: schedule()
  Component.onCompleted: schedule()

  property Timer delay: Timer {
    interval: 2000
    onTriggered: {
      if (!root.cfg.enabled || !root.desired || setter.running) return
      root.pendingKey = root.source + ":" + root.desired
      setter.command = ["omarchy-powerprofiles-set", root.source, root.desired]
      setter.running = true
    }
  }
  property Process setter: Process {
    property string attemptedKey: ""
    onStarted: attemptedKey = root.pendingKey
    onExited: (exitCode, exitStatus) => {
      if (exitCode === 0) root.appliedKey = attemptedKey
      else console.warn("Automatic power profile change failed:", exitCode)
      if (root.cfg.enabled && root.desired && root.source + ":" + root.desired !== attemptedKey) root.schedule()
    }
  }
  property Timer startupRetry: Timer {
    interval: 8000
    running: true
    onTriggered: {
      if (root.cfg.enabled && root.desired) {
        root.appliedKey = ""
        root.schedule()
      }
    }
  }
}

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import ".."

QtObject {
  id: root

  readonly property string script: String(Qt.resolvedUrl("../scripts/google-calendar.py")).replace("file://", "")
  readonly property string clientId: String(Config.o.dashboard.googleCalendarClientId || "").trim()
  readonly property string clientSecret: String(Config.o.dashboard.googleCalendarClientSecret || "").trim()
  property var events: []
  property string status: "disconnected"
  property string error: ""
  property bool busy: false
  property bool authPending: false
  property string rangeStart: ""
  property string rangeEnd: ""

  function request(start, end) {
    if (!Config.o.dashboard.googleCalendarClientId || status !== "connected" || busy) return
    if (!start || !end) {
      const now = new Date()
      start = new Date(now.getFullYear(), now.getMonth(), 1).toISOString()
      end = new Date(now.getFullYear(), now.getMonth() + 1, 1).toISOString()
    }
    rangeStart = start
    rangeEnd = end
    syncProcess.command = ["/usr/bin/python3", "-I", "-S", "-B", script,
      "sync", Config.o.dashboard.googleCalendarClientId, Config.o.dashboard.googleCalendarClientSecret, start, end]
    busy = true
    syncProcess.running = true
  }

  function connect() {
    const clientId = String(Config.o.dashboard.googleCalendarClientId || "").trim()
    if (!clientId) return
    if (busy) return
    error = ""
    authPending = true
    busy = true
    authTimeout.restart()
    authProcess.command = ["/usr/bin/python3", "-I", "-S", "-B", script, "authorize", clientId, clientSecret]
    authProcess.running = true
  }

  function disconnect() {
    if (busy) return
    busy = true
    error = ""
    disconnectProcess.running = true
  }
  function checkStatus() { statusProcess.running = true }

  onClientIdChanged: checkStatus()

  function parse(output) {
    try {
      const result = JSON.parse(String(output || "").trim())
      if (result.error) {
        error = result.error
        return false
      }
      events = Array.isArray(result.events) ? result.events : []
      status = "connected"
      error = ""
      return true
    } catch (e) {
      error = "Calendar tidak mengembalikan data yang valid."
      return false
    }
  }

  property Process statusProcess: Process {
    running: true
    command: ["/usr/bin/python3", "-I", "-S", "-B", root.script, "status", root.clientId]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          root.status = JSON.parse(text).connected ? "connected" : "disconnected"
          if (root.status === "connected") root.authPending = false
          if (root.authPending && root.status !== "connected") {
            root.error = "Google callback selesai, tetapi token Calendar belum tersimpan. Coba Connect Google lagi."
            root.authPending = false
          }
          if (root.status === "connected" && root.rangeStart && root.rangeEnd) root.request(root.rangeStart, root.rangeEnd)
        }
        catch (e) { root.status = "disconnected" }
      }
    }
  }

  property Process authProcess: Process {
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        const output = String(text || "").trim()
        if (!output) return
        try {
          const result = JSON.parse(output)
          if (result.error) root.error = result.error
        } catch (e) {}
      }
    }
    onExited: code => {
      root.authTimeout.stop()
      root.busy = false
      if (code === 0) {
        root.checkStatus()
      } else {
        root.authPending = false
        if (!root.error) root.error = "Google Calendar belum berhasil tersambung. Coba lagi."
      }
    }
  }

  property Timer authTimeout: Timer {
    interval: 300000
    onTriggered: {
      if (!root.authProcess.running) return
      root.authProcess.running = false
      root.busy = false
      root.authPending = false
      root.error = "Google authorization timed out. Click Add account to try again."
    }
  }

  property Process syncProcess: Process {
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.parse(text)
    }
    onExited: code => {
      root.busy = false
      if (code !== 0 && !root.error) root.error = "Sinkronisasi Google Calendar gagal."
    }
  }

  property Process disconnectProcess: Process {
    command: ["/usr/bin/python3", "-I", "-S", "-B", root.script, "disconnect"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          const result = JSON.parse(text || "{}")
          if (result.error) root.error = result.error
        } catch (e) {}
      }
    }
    onExited: code => {
      root.busy = false
      if (code !== 0) return
      root.status = "disconnected"
      root.events = []
      root.error = ""
    }
  }

  property Timer refreshTimer: Timer {
    interval: 300000
    repeat: true
    running: root.status === "connected"
    onTriggered: if (root.rangeStart && root.rangeEnd) root.request(root.rangeStart, root.rangeEnd)
  }
}

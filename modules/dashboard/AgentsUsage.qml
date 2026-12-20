import QtQuick
import Quickshell
import Quickshell.Io

Item {
  id: root

  readonly property string usageDir: (Quickshell.env("XDG_STATE_HOME")
    || (Quickshell.env("HOME") || "") + "/.local/state") + "/omarchy/agents/usage"
  property var agentIds: []
  property var records: []
  property var enabledProviders: records.map(root.providerFromRecord).filter(root.providerHasData)
  readonly property var panelProviders: enabledProviders

  function number(value) {
    const n = Number(value || 0)
    return isFinite(n) ? n : 0
  }

  function providerHasData(provider) {
    return number(provider.totalPrompts) > 0
      || number(provider.totalSessions) > 0
      || number(provider.activeDays) > 0
      || number(provider.todayPrompts) > 0
      || number(provider.todaySessions) > 0
      || (provider.limits && provider.limits.length > 0)
      || !!provider.balance
      || !!provider.spend
      || provider.ready === true && provider.tierLabel !== ""
  }

  function providerFromRecord(record) {
    if (!record) return null
    return Object.assign({}, record, {
      providerId: String(record.id || ""),
      providerName: String(record.name || record.id || ""),
      accountName: String(record.accountName || ""),
      limits: Array.isArray(record.limits) ? record.limits : [],
      spend: record.spend || null,
      balance: record.balance || null,
      modelUsage: record.modelUsage || ({})
    })
  }

  function applyListing(output) {
    const ids = String(output || "").split("\n")
      .map(line => line.trim())
      .filter(line => line.endsWith(".json"))
      .map(line => line.slice(0, -5))
      .sort()
    if (JSON.stringify(ids) === JSON.stringify(agentIds)) {
      reloadRecords()
      return
    }
    agentIds = ids
    records = []
  }

  function rebuildRecords() {
    const next = []
    for (let i = 0; i < recordInstantiator.count; i++) {
      const record = recordInstantiator.objectAt(i)
      if (record && record.record) next.push(record.record)
    }
    records = next
  }

  function reloadRecords() {
    for (let i = 0; i < recordInstantiator.count; i++) {
      const record = recordInstantiator.objectAt(i)
      if (record) record.reload()
    }
  }

  function refresh() {
    if (!updateProcess.running) updateProcess.running = true
  }

  function formatTokenCount(value) {
    const n = number(value)
    if (n >= 1e9) return (n / 1e9).toFixed(1) + "B"
    if (n >= 1e6) return (n / 1e6).toFixed(1) + "M"
    if (n >= 1e3) return (n / 1e3).toFixed(1) + "K"
    return String(Math.round(n))
  }

  function friendlyModelName(id) {
    if (!id) return "Unknown model"
    const parts = String(id).replace(/^claude-/, "").split("-")
    const words = []
    let version = []
    for (const part of parts) {
      if (!part) continue
      if (/^\d/.test(part)) {
        version.push(part)
        continue
      }
      if (version.length) {
        words.push(version.join("."))
        version = []
      }
      words.push(part === "gpt" ? "GPT" : part.charAt(0).toUpperCase() + part.slice(1))
    }
    if (version.length) words.push(version.join("."))
    return words.join(" ") || "Unknown model"
  }

  Process {
    id: listProcess
    command: ["find", root.usageDir, "-maxdepth", "1", "-name", "*.json", "-printf", "%f\n"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.applyListing(text)
    }
  }

  Process {
    id: updateProcess
    command: ["omarchy-agent-usage-update", "--force"]
    onExited: root.rescan()
  }

  Instantiator {
    id: recordInstantiator
    model: root.agentIds
    delegate: AgentRecord {
      required property string modelData
      agentId: modelData
      path: root.usageDir + "/" + modelData + ".json"
      onRecordChanged: root.rebuildRecords()
    }
    onObjectAdded: root.rebuildRecords()
    onObjectRemoved: root.rebuildRecords()
  }

  component AgentRecord: Item {
    id: recordRoot
    property string agentId: ""
    property string path: ""
    property var record: null
    property string parsedText: ""

    function reload() { file.reload() }

    FileView {
      id: file
      path: recordRoot.path
      watchChanges: true
      printErrors: false
      onFileChanged: reload()
      onLoaded: {
        const content = String(text() || "")
        const key = content.replace(/"updatedAt"\s*:\s*"[^"]*"/, "")
        if (recordRoot.record && key === recordRoot.parsedText) return
        try {
          const parsed = JSON.parse(content)
          recordRoot.record = parsed && typeof parsed === "object" ? parsed : null
          recordRoot.parsedText = recordRoot.record ? key : ""
        } catch (error) {
          recordRoot.record = null
          recordRoot.parsedText = ""
        }
      }
      onLoadFailed: {
        recordRoot.record = null
        recordRoot.parsedText = ""
      }
    }
  }

  function rescan() {
    if (!listProcess.running) listProcess.running = true
  }

  Component.onCompleted: rescan()
}

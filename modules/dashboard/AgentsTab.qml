import QtQuick
import QtQuick.Layouts
import Quickshell
import "../.."

// Dashboard view for Omarchy's first-party Agents plugin. Usage records are
// read from the same state directory and refreshed with Omarchy's collector.
Item {
  id: root

  property bool active: false
  readonly property string omarchyPath: Quickshell.env("OMARCHY_PATH") || "/usr/share/omarchy"
  readonly property Item usage: usageLoader.item
  readonly property var providers: usage ? (usage.panelProviders.length ? usage.panelProviders : usage.enabledProviders) : []
  readonly property var visibleProviders: providers.slice(0, 5)
  readonly property bool sourceReady: usageLoader.status === Loader.Ready
  readonly property string topModel: dominantModel()

  implicitWidth: Tk.px(1040)
  implicitHeight: content.implicitHeight

  function number(value) {
    const n = Number(value || 0)
    return isFinite(n) ? n : 0
  }

  function modelTokens(model) {
    if (!model) return 0
    return number(model.inputTokens) + number(model.outputTokens)
      + number(model.cacheReadInputTokens) + number(model.cacheCreationInputTokens)
  }

  function dominantModel() {
    let best = ""
    let amount = 0
    for (let i = 0; i < providers.length; i++) {
      const models = providers[i].modelUsage || {}
      for (const id in models) {
        const total = modelTokens(models[id])
        if (total > amount) {
          amount = total
          best = id
        }
      }
    }
    return best && usage ? usage.friendlyModelName(best) : ""
  }

  function providerMeter(provider) {
    if (provider && provider.limits && provider.limits.length > 0)
      return Math.max(0, Math.min(1, number(provider.limits[0].percent)))
    if (provider && provider.spend && number(provider.spend.cap) > 0)
      return Math.max(0, Math.min(1, number(provider.spend.amount) / number(provider.spend.cap)))
    return 0
  }

  function hasMeter(provider) {
    return !!provider && ((provider.limits && provider.limits.length > 0)
      || (provider.spend && number(provider.spend.cap) > 0))
  }

  function providerSubtitle(provider) {
    if (provider.accountName) return provider.accountName
    if (provider.tierLabel) return provider.tierLabel
    if (provider.usageStatusText) return provider.usageStatusText
    const prompts = number(provider.totalPrompts)
    const sessions = number(provider.totalSessions)
    if (prompts || sessions) return prompts + " prompts · " + sessions + " sessions"
    return "Usage available"
  }

  function resetText(limit) {
    if (!limit) return ""
    const reset = new Date(String(limit.resetsAt || ""))
    if (isNaN(reset.getTime())) return String(limit.label || "Usage")
    const minutes = Math.max(0, Math.round((reset.getTime() - Date.now()) / 60000))
    if (minutes < 60) return (limit.label || "Limit") + " · " + minutes + "m"
    const hours = Math.floor(minutes / 60)
    if (hours < 24) return (limit.label || "Limit") + " · " + hours + "h"
    return (limit.label || "Limit") + " · " + Math.floor(hours / 24) + "d"
  }

  function statsText(provider) {
    if (!provider) return ""
    const prompts = number(provider.todayPrompts)
    const tokens = number(provider.todayTotalTokens)
    if (prompts || tokens) {
      const tokenText = usage ? usage.formatTokenCount(tokens) + " tokens" : ""
      return prompts + " today" + (tokenText ? " · " + tokenText : "")
    }
    return number(provider.totalPrompts) + " prompts total"
  }

  function openNativePanel() {
    Quickshell.execDetached(["omarchy-shell", "omarchy.agents", "open"])
  }

  function editInstructions() {
    Quickshell.execDetached(["omarchy-agent-instructions", "--edit"])
  }

  function startPrompt(kind) {
    Quickshell.execDetached(["omarchy-agent-make", kind])
  }

  onActiveChanged: if (active && usage) Qt.callLater(() => usage.refresh())

  Loader {
    id: usageLoader
    active: true
    source: Qt.resolvedUrl("AgentsUsage.qml")
  }

  ColumnLayout {
    id: content
    width: root.width
    spacing: Tk.spacing.small

    GlassCard {
      Layout.fillWidth: true
      implicitHeight: heroRow.implicitHeight + Tk.padding.medium * 2
      radius: Tk.rounding.extraLarge
      fill: Colours.m3surfaceContainer

      RowLayout {
        id: heroRow
        anchors.fill: parent
        anchors.margins: Tk.padding.medium
        spacing: Tk.spacing.small

        MShape {
          implicitSize: Tk.px(44)
          shape: "cookie4"
          color: Colours.m3primaryContainer
          MIcon {
            anchors.centerIn: parent
            text: "smart_toy"
            size: Tk.iconSize.medium
            fill: 1
            color: Colours.m3onPrimaryContainer
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          spacing: Tk.spacing.extraSmall
          MText {
            text: "Agents"
            font.pointSize: Tk.title.medium
            weight: Font.Medium
          }
          MText {
            text: root.topModel ? "MOSTLY " + root.topModel : root.providers.length + " AGENTS TRACKED"
            color: Colours.m3onSurfaceVariant
            font.pointSize: Tk.label.small
            font.capitalization: Font.AllUppercase
            font.letterSpacing: Tk.px(1)
          }
        }

        IconButton {
          type: "tonal"
          icon: "description"
          Accessible.name: "Edit agent instructions"
          onClicked: root.editInstructions()
        }
        IconButton {
          type: "tonal"
          icon: "add"
          Accessible.name: "Open Agents panel"
          onClicked: root.openNativePanel()
        }
      }
    }

    GridLayout {
      Layout.fillWidth: true
      columns: 2
      rowSpacing: Tk.spacing.small
      columnSpacing: Tk.spacing.small
      visible: root.sourceReady && root.visibleProviders.length > 0

      Repeater {
        model: root.visibleProviders

        GlassCard {
          required property var modelData
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          implicitHeight: providerColumn.implicitHeight + Tk.padding.medium * 2
          radius: Tk.rounding.large
          fill: Colours.m3surfaceContainer

          ColumnLayout {
            id: providerColumn
            anchors.fill: parent
            anchors.margins: Tk.padding.medium
            spacing: Tk.spacing.small

            RowLayout {
              Layout.fillWidth: true
              spacing: Tk.spacing.medium

              Item {
                implicitWidth: Tk.px(34)
                implicitHeight: Tk.px(34)
                Image {
                  id: providerMark
                  anchors.fill: parent
                  fillMode: Image.PreserveAspectFit
                  source: root.omarchyPath + "/shell/plugins/agents/assets/" + modelData.providerId + ".svg"
                  onStatusChanged: if (status === Image.Error && source !== root.omarchyPath + "/shell/plugins/agents/assets/agent.svg") source = root.omarchyPath + "/shell/plugins/agents/assets/agent.svg"
                }
                MIcon {
                  anchors.centerIn: parent
                  visible: providerMark.status !== Image.Ready
                  text: "smart_toy"
                  size: Tk.iconSize.medium
                  color: Colours.m3primary
                }
              }

              ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                MText {
                  text: modelData.providerName
                  font.pointSize: Tk.body.medium
                  weight: Font.Medium
                }
                MText {
                  text: root.providerSubtitle(modelData)
                  color: Colours.m3onSurfaceVariant
                  elide: Text.ElideRight
                  Layout.fillWidth: true
                }
              }

              MText {
                visible: modelData.limits && modelData.limits.length > 0
                text: Math.round(root.providerMeter(modelData) * 100) + "%"
                color: root.providerMeter(modelData) >= 0.8 ? Colours.m3error : Colours.m3primary
                font.pointSize: Tk.body.medium
                weight: Font.Medium
              }
            }

            MProgress {
              Layout.fillWidth: true
              visible: root.hasMeter(modelData)
              value: root.providerMeter(modelData)
              fgColour: root.providerMeter(modelData) >= 0.8 ? Colours.m3error : Colours.m3primary
            }

            RowLayout {
              Layout.fillWidth: true
              visible: root.hasMeter(modelData) || root.statsText(modelData) !== ""
              MText {
                Layout.fillWidth: true
                text: modelData.limits && modelData.limits.length > 0 ? root.resetText(modelData.limits[0]) : ""
                color: Colours.m3onSurfaceVariant
                elide: Text.ElideRight
              }
              MText {
                text: root.statsText(modelData)
                color: Colours.m3onSurfaceVariant
                horizontalAlignment: Text.AlignRight
              }
            }
          }
        }
      }
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: Tk.spacing.small
      visible: root.sourceReady && root.visibleProviders.length === 0
      MIcon {
        Layout.alignment: Qt.AlignHCenter
        text: "smart_toy"
        size: Tk.iconSize.extraLarge * 2
        color: Colours.m3onSurfaceVariant
      }
      MText {
        Layout.alignment: Qt.AlignHCenter
        text: "No agent usage recorded yet"
        font.pointSize: Tk.title.medium
        weight: Font.Medium
      }
      MText {
        Layout.alignment: Qt.AlignHCenter
        text: "Open Agents to sign in or refresh usage"
        color: Colours.m3onSurfaceVariant
      }
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: Tk.spacing.small
      visible: root.sourceReady && root.providers.length > 0

      MText {
        text: "MAKE SOMETHING COOL"
        color: Colours.m3onSurfaceVariant
        font.pointSize: Tk.label.medium
        font.capitalization: Font.AllUppercase
        font.letterSpacing: Tk.px(1)
      }

      GridLayout {
        Layout.fillWidth: true
        columns: 2
        rowSpacing: Tk.spacing.small
        columnSpacing: Tk.spacing.small

        IconTextButton { Layout.fillWidth: true; icon: "palette"; text: "Theme"; type: "tonal"; shapeMorph: true; onClicked: root.startPrompt("theme") }
        IconTextButton { Layout.fillWidth: true; icon: "extension"; text: "Plugin"; type: "tonal"; shapeMorph: true; onClicked: root.startPrompt("plugin") }
        IconTextButton { Layout.fillWidth: true; icon: "web_asset"; text: "App"; type: "tonal"; shapeMorph: true; onClicked: root.startPrompt("app") }
        IconTextButton { Layout.fillWidth: true; icon: "sports_esports"; text: "Game"; type: "tonal"; shapeMorph: true; onClicked: root.startPrompt("game") }
      }
    }
  }
}

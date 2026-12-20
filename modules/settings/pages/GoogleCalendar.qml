import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../.."

ConnectedRect {
  id: root
  property var row
  property var settings
  readonly property string clientId: CalendarSync.clientId
  implicitHeight: content.implicitHeight + Tk.padding.large

  ColumnLayout {
    id: content
    anchors.fill: parent
    anchors.leftMargin: Tk.padding.largeIncreased
    anchors.rightMargin: Tk.padding.largeIncreased
    anchors.topMargin: Tk.padding.medium
    anchors.bottomMargin: Tk.padding.medium
    spacing: Tk.spacing.medium

    MText {
      Layout.fillWidth: true
      text: "Add a Google OAuth Desktop client to show events from your subscribed calendars. Access is read-only."
      color: Colours.m3onSurfaceVariant
      wrapMode: Text.WordWrap
    }
    MText {
      Layout.fillWidth: true
      text: "1. Open Google Cloud Console and create an OAuth client. 2. Copy the client ID and client secret below. 3. Click Connect Google."
      color: Colours.m3outline
      wrapMode: Text.WordWrap
    }
    RowLayout {
      Layout.fillWidth: true
      spacing: Tk.spacing.small
      IconTextButton {
        type: "tonal"
        icon: "open_in_new"
        text: "Open Google Cloud Console"
        onClicked: Quickshell.execDetached(["xdg-open", "https://console.cloud.google.com/apis/credentials"])
      }
      IconTextButton {
        type: "text"
        icon: "help_outline"
        text: "OAuth guide"
        onClicked: Quickshell.execDetached(["xdg-open", "https://developers.google.com/identity/protocols/oauth2/native-app"])
      }
    }
    RowLayout {
      Layout.fillWidth: true
      MText { Layout.fillWidth: true; text: "OAuth client ID"; weight: Font.Medium }
      OutlinedField {
        id: clientField
        Layout.preferredWidth: Tk.px(330)
        Layout.maximumWidth: root.width * 0.58
        verticalPadding: Tk.padding.small
        text: root.clientId
        placeholderText: "xxxx.apps.googleusercontent.com"
        onEditingFinished: {
          Config.set("dashboard.googleCalendarClientId", text.trim())
          CalendarSync.error = ""
          CalendarSync.checkStatus()
        }
      }
    }
    RowLayout {
      Layout.fillWidth: true
      MText { Layout.fillWidth: true; text: "OAuth client secret"; weight: Font.Medium }
      OutlinedField {
        id: clientSecretField
        Layout.preferredWidth: Tk.px(330)
        Layout.maximumWidth: root.width * 0.58
        verticalPadding: Tk.padding.small
        text: Config.o.dashboard.googleCalendarClientSecret
        placeholderText: "GOCSPX-…"
        field.echoMode: TextInput.Password
        onEditingFinished: Config.set("dashboard.googleCalendarClientSecret", text.trim())
      }
    }
    MText {
      Layout.fillWidth: true
      text: CalendarSync.status === "connected"
        ? "Connected · refreshes automatically every 5 minutes"
        : "Create an OAuth client with application type “Desktop app” in Google Cloud Console, then paste its client ID above."
      color: CalendarSync.status === "connected" ? Colours.m3primary : Colours.m3outline
      wrapMode: Text.WordWrap
    }
    MText {
      Layout.fillWidth: true
      visible: CalendarSync.error !== ""
      text: CalendarSync.error
      color: Colours.m3error
      wrapMode: Text.WordWrap
    }
    RowLayout {
      Layout.alignment: Qt.AlignRight
      spacing: Tk.spacing.small
      IconTextButton {
        visible: CalendarSync.status === "connected"
        type: "tonal"
        icon: "link_off"
        text: "Disconnect"
        disabled: CalendarSync.busy
        onClicked: CalendarSync.disconnect()
      }
      IconTextButton {
        id: connectButton
        type: "filled"
        icon: CalendarSync.status === "connected" ? "sync" : "login"
        text: CalendarSync.busy ? "Connecting…" : CalendarSync.status === "connected" ? "Sync now" : "Connect Google"
        disabled: CalendarSync.busy || clientField.text.trim() === "" || clientSecretField.text.trim() === ""
        onClicked: {
          if (CalendarSync.status !== "connected") {
            const value = clientField.text.trim()
            if (value) {
              Config.set("dashboard.googleCalendarClientId", value)
              Config.set("dashboard.googleCalendarClientSecret", clientSecretField.text.trim())
              CalendarSync.checkStatus()
            }
          }
          CalendarSync.status === "connected"
            ? CalendarSync.request(CalendarSync.rangeStart, CalendarSync.rangeEnd)
            : CalendarSync.connect()
        }
      }
    }
  }
}

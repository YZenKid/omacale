import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../.."

ConnectedRect {
  id: root
  property var row
  property var settings
  property bool first
  property bool last

  readonly property string path: Config.o.dashboard.profileImage
  readonly property string imagePath: path || Quickshell.env("HOME") + "/.face"
  implicitHeight: rowLayout.implicitHeight + Tk.padding.medium * 2

  RowLayout {
    id: rowLayout
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    anchors.leftMargin: Tk.padding.largeIncreased
    anchors.rightMargin: Tk.padding.medium
    spacing: Tk.spacing.medium

    Rectangle {
      Layout.preferredWidth: Tk.iconSize.extraLarge
      Layout.preferredHeight: Tk.iconSize.extraLarge
      radius: Tk.rounding.medium
      color: Colours.m3surfaceContainerHighest
      clip: true
      Image {
        id: profileImage
        anchors.fill: parent
        source: "file://" + root.imagePath
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: Tk.px(128)
        sourceSize.height: Tk.px(128)
        visible: status === Image.Ready
      }
      MIcon {
        anchors.centerIn: parent
        text: "person"
        color: Colours.m3onSurfaceVariant
        visible: profileImage.status !== Image.Ready
      }
    }

    RowLabel {
      Layout.fillWidth: true
      text: "Profile picture"
      subtext: root.path ? root.path.slice(root.path.lastIndexOf("/") + 1) : "Uses ~/.face"
    }

    IconButton {
      visible: root.path !== ""
      type: "text"
      icon: "restart_alt"
      onClicked: Config.set("dashboard.profileImage", "")
    }
    IconButton {
      type: "tonal"
      icon: "folder_open"
      onClicked: root.settings.fileRequested("Select a profile picture", ["png", "jpg", "jpeg", "webp"],
        path => Config.set("dashboard.profileImage", path))
    }
  }
}

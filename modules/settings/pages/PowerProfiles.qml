import QtQuick
import QtQuick.Layouts
import "../../.."

ColumnLayout {
  id: root
  property var row
  property var settings
  readonly property var cfg: Config.o.power.autoProfile
  readonly property var profiles: [
    { value: "power-saver", label: "Power saver", icon: "energy_savings_leaf" },
    { value: "balanced", label: "Balanced", icon: "balance" },
    { value: "performance", label: "Performance", icon: "rocket_launch" }
  ]
  spacing: Tk.spacing.extraSmall / 2

  MText {
    Layout.fillWidth: true
    Layout.bottomMargin: Tk.spacing.small
    text: "Choose a profile for battery and charging."
    color: Colours.m3onSurfaceVariant
    wrapMode: Text.WordWrap
  }
  RowToggle {
    Layout.fillWidth: true
    row: ({ key: "power.autoProfile.enabled", label: "Automatic power profiles", subtext: "Switch when the power source or battery level changes" })
    settings: root.settings
  }
  ColumnLayout {
    Layout.fillWidth: true
    visible: root.cfg.enabled
    spacing: Tk.spacing.extraSmall / 2
    MText {
      Layout.topMargin: Tk.spacing.medium
      text: "On battery"
      font.pointSize: Tk.title.small
      weight: Font.Medium
    }
    RowSelect {
      Layout.fillWidth: true
      row: ({ key: "power.autoProfile.batteryStrategy", label: "Battery strategy", options: [
        { value: "single", label: "Single profile", icon: "battery_full" },
        { value: "low-override", label: "Low battery override", icon: "battery_4_bar" },
        { value: "three-zone", label: "Three zones", icon: "battery_saver" }
      ] })
      settings: root.settings
    }
    RowSelect {
      Layout.fillWidth: true
      row: ({ key: "power.autoProfile.batteryMiddleProfile", label: root.cfg.batteryStrategy === "single" ? "Battery profile" : root.cfg.batteryStrategy === "three-zone" ? "Middle battery profile" : "Normal battery profile", subtext: root.cfg.batteryStrategy === "single" ? "Used at every battery level" : root.cfg.batteryStrategy === "three-zone" ? "Used between the two thresholds" : "Used at or above the threshold", options: root.profiles })
      settings: root.settings
    }
    RowStepper {
      Layout.fillWidth: true
      visible: root.cfg.batteryStrategy !== "single"
      row: ({ key: "power.autoProfile.batterySaverBelow", label: "Low battery below (%)", subtext: "Switch below this battery percentage", from: 5, to: root.cfg.batteryStrategy === "three-zone" ? Math.max(5, root.cfg.batteryPerformanceAbove - 1) : 95, step: 5 })
      settings: root.settings
    }
    RowSelect {
      Layout.fillWidth: true
      visible: root.cfg.batteryStrategy !== "single"
      row: ({ key: "power.autoProfile.batteryLowProfile", label: "Low battery profile", subtext: "Used below the threshold", options: root.profiles })
      settings: root.settings
    }
    RowStepper {
      Layout.fillWidth: true
      visible: root.cfg.batteryStrategy === "three-zone"
      row: ({ key: "power.autoProfile.batteryPerformanceAbove", label: "High battery above (%)", subtext: "Switch above this battery percentage", from: Math.min(95, root.cfg.batterySaverBelow + 1), to: 95, step: 5 })
      settings: root.settings
    }
    RowSelect {
      Layout.fillWidth: true
      visible: root.cfg.batteryStrategy === "three-zone"
      row: ({ key: "power.autoProfile.batteryHighProfile", label: "High battery profile", subtext: "Used above the upper threshold", options: root.profiles })
      settings: root.settings
    }
    MText {
      Layout.topMargin: Tk.spacing.medium
      text: "When charging"
      font.pointSize: Tk.title.small
      weight: Font.Medium
    }
    RowSelect {
      Layout.fillWidth: true
      row: ({ key: "power.autoProfile.onCharger", label: "Charging profile", subtext: "Used while the charger is connected", options: root.profiles })
      settings: root.settings
    }
  }
}

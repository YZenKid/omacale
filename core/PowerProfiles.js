.pragma library

function selectProfile(config, onBattery, percentage) {
  if (!onBattery) return config.onCharger
  if (config.batteryStrategy === "single") return config.batteryMiddleProfile
  if (!isFinite(percentage) || percentage < 0 || percentage > 100) return null
  if (percentage < config.batterySaverBelow) return config.batteryLowProfile
  if (config.batteryStrategy === "three-zone" && percentage > Math.max(config.batteryPerformanceAbove, config.batterySaverBelow - 1))
    return config.batteryHighProfile
  return config.batteryMiddleProfile
}

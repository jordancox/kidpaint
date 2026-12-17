// js/util/cache.js: each stamp remembers its own big size and colour shift (KiddoPaint.Cache), so a letter made bigger
// or recoloured with the sliders stays that way the next time it's picked.
extension KP {
    enum Cache {
        struct StampSetting {
            var hueShift: Double
            var altSize: Double
        }

        nonisolated(unsafe) static var StampSettings: [String: StampSetting] = [:]
        static let Defaults = StampSetting(hueShift: 0, altSize: 144)

        static func getStampSettings(_ stamp: String) -> StampSetting {
            if StampSettings[stamp] == nil {
                StampSettings[stamp] = StampSetting(hueShift: Defaults.hueShift, altSize: Defaults.altSize)
            }
            return StampSettings[stamp]!
        }

        /// (The JavaScript names the setting with a string, 'altSize' or 'hueShift'; here it is a key path.)
        static func setStampSetting(_ stamp: String, _ setting: WritableKeyPath<StampSetting, Double>, _ value: Double) {
            if StampSettings[stamp] == nil {
                StampSettings[stamp] = StampSetting(hueShift: Defaults.hueShift, altSize: Defaults.altSize)
            }
            StampSettings[stamp]![keyPath: setting] = value
        }
    }
}

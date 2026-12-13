# Bruci — behaviour sheet

Every number that shapes how Bruci behaves, where it lives in the code, and
where the value came from. **Clean room:** nothing inside the reference app
was read and no screenshots were provided, so every value below is an
**estimate** based on the reference app's publicly known behaviour. Each value
is defined in exactly one place so the owner can change it.

| Group | Value | Setting | Source |
|---|---|---|---|
| Location | Distance filter between GPS updates | 25 m | estimated — `GeolocatorLocationSource.distanceFilterMeters` |
| Location | Android update interval | 30 s | estimated — `GeolocatorLocationSource._settings` |
| Location | Accuracy requested | high | estimated |
| Location | Location stream restart after an error | 15 s | estimated — `LocationTracker.restartDelay` |
| History | Store a history point after moving | 50 m | estimated — `LocationTracker.historyMinDistanceMeters` |
| History | …or after this much time | 5 min | estimated — `LocationTracker.historyMinInterval` |
| History | Stay cluster radius (timeline) | 150 m | estimated — `HistoryTimelineBuilder.stayRadiusMeters` |
| History | Minimum stay to show as a place visit | 5 min | estimated — `HistoryTimelineBuilder.minStay` |
| History | Offline queue size | 2000 points | estimated — `HivePendingSyncRepository.maxPending` |
| Presence | "Since" resets after moving | 100 m | estimated — `MemberStatusRules.sameSpotMeters` |
| Presence | Location shown as outdated after | 1 h | estimated — `MemberStatusRules.staleAfter` |
| Battery | Low-battery alert threshold | 10 % | estimated — `MemberStatusRules.lowBatteryThreshold` |
| Places | Default radius | 150 m | estimated — `PlaceEditorScreen.defaultRadius` |
| Places | Radius range | 75–1500 m | estimated — `PlaceEditorScreen.minRadius/maxRadius` |
| Places | Exit hysteresis (extra distance before "left") | 50 m | estimated — `GeofenceEngine.exitBufferMeters` |
| Places | Ignore fixes worse than | 200 m | estimated — `GeofenceEngine.maxAccuracyMeters` |
| Places | New place: alerts for every other member | on (arrive + leave) | estimated — `CircleController.savePlace` |
| Driving | Drive starts above | 6.7 m/s (15 mph) for 30 s | estimated — `DriveDetector` |
| Driving | Drive ends below | 2 m/s for 3 min | estimated — `DriveDetector` |
| Driving | Minimum drive length kept | 500 m | estimated — `DriveDetector.minDistanceMeters` |
| Driving | Summary window | 7 days | estimated — `DrivingTab.window` |
| Circles | Invite code length | 6 characters (shown ABC-DEF) | estimated — `InviteCode.length` |
| Circles | Invite code validity | 7 days | estimated — `InviteCode.validity` |
| Circles | Circle name max length | 40 | estimated — `CreateCircleScreen.maxNameLength` |
| SOS | Hold the button for | 2 s | estimated — `MotionDurations.sosHold` |
| SOS | Countdown before sending (cancellable) | 10 s | estimated — `SafetyController.countdownSeconds` |
| Plans | Free: places with alerts | 2 | estimated — `MembershipRules.freePlaceAlertLimit` |
| Plans | History days Free / Silver / Gold / Platinum | 2 / 7 / 30 / 30 | estimated — `MembershipRules.historyDays` |
| Plans | Crash detection from | Silver | estimated — `MembershipRules.requiredTier` |
| Plans | Driver reports from | Gold | estimated — `MembershipRules.requiredTier` |
| Map | Default zoom / member focus zoom | 15 / 16 | estimated — `MapTokens` |
| Map | Bottom sheet snap points | 18 % / 40 % / 92 % of the screen | estimated — `MapTokens.sheetSnapSizes` |
| Photo | Profile photo max size | 512 px, JPEG 80 | estimated — `DevicePhotoPicker` |

## Controls and layout (estimated from the reference app's public layout)

- Home has four bottom tabs: **Location, Driving, Safety, Membership**.
- Location tab: full-screen map; top row has **Settings** (left), the **circle
  switcher** pill (centre) and **map type** (right). Above the sheet: **Check
  in** (left), **Recenter** and a red **SOS** button (right).
- Draggable sheet with **People / Items / Places**. Tapping a person (row or
  pin) focuses the map and shows their details with **History** and
  **Directions** (or **Check in** for yourself).
- Settings: profile row, circle settings (Circle management, Smart
  notifications, Location sharing), universal settings (Account, Drive
  detection, Distance units, Privacy & security, About, Log out).

# Bruci — behaviour sheet

Every number that shapes how Bruci behaves, where it lives in the code, and
where the value came from. **Clean room:** the rows above were estimated without reading the reference
app. The *Map pins* and *Map camera* rows were later checked against the
reference app's installed package (resources, animation files and class/string
names; no code or artwork copied) and say "observed" or "estimated" per value. Each value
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
| Map | Automatic layer: switch to Satellite at or above | zoom 17.5 | configurable, not validated — `MapLayerResolver.enterSatelliteZoom` |
| Map | Automatic layer: back to Street at or below | zoom 16.5 | configurable, not validated — `MapLayerResolver.exitSatelliteZoom` |
| Map | Overlays fade out on manual gesture / back after the last one | 200 ms out, 1 s pause, 300 ms in | owner's spec — `AutoHideOverlay`, `OverlayVisibility.restoreDelay` |
| Presence | "Since" resets after moving | 100 m | estimated — `MemberStatusRules.sameSpotMeters` |
| Presence | Location shown as outdated after | 1 h | estimated — `MemberStatusRules.staleAfter` |
| Battery | Low-battery alert threshold | 10 % | estimated — `MemberStatusRules.lowBatteryThreshold` |
| Places | Default radius | 150 m | estimated — `PlaceEditorScreen.defaultRadius` |
| Places | Radius range | 75–1500 m | estimated — `PlaceEditorScreen.minRadius/maxRadius` |
| Places | Exit hysteresis (extra distance before "left") | 50 m | estimated — `GeofenceEngine.exitBufferMeters` |
| Places | Ignore fixes worse than | 200 m | estimated — `GeofenceEngine.maxAccuracyMeters` |
| Places | New place: alerts for every other member | on (arrive + leave) | estimated — `CircleController.savePlace` |
| Circles | Circle name max length | 40 | estimated — `Circle.maxNameLength` |
| Circles | Group description max length | 200 | estimated — `Circle.maxDescriptionLength` |
| Circles | Who can edit the group and add people | every member (no administrator) | owner's rule |
| Circles | Maximum members | 51 per group, checked in the app and in the security rules | owner's rule — `Circle.maxMembers` |
| Circles | Removing a member | any member removes any other at once, no vote and no approval | owner's rule — `CircleRepository.removeMember` |
| Circles | Deleting a group | only when the last member leaves; the group and everything inside it (places, alerts, check-ins with comments, Rastros, member history) are deleted in batches of 400 documents, then the group and the last member's own document in one final batch | owner's rule — `FirestoreCircleRepository._deleteGroup` |
| Circles | Who can be added | only the adder's connections (both follow each other); nobody new is connected from a group, there is no invite code, link, QR, search or join request | owner's rule — `CircleRepository.addMember`, `connected()` in `firestore.rules` |
| Circles | Visibility | groups are private and cannot be found or joined; strangers see nothing | owner's rule |
| Circles | Added person's location sharing | starts off, they turn it on themselves | decision — `CircleRepository.addMember`, `firestore.rules` |
| Connections | Creating one | not built yet: `connections/{pair}` is only read by the app, written by the backend once both sides agreed | owner's rule — `ConnectionRepository` |
| Map | Default zoom / member focus zoom | 15 / 16 | estimated — `MapTokens` |
| Map | Bottom sheet snap points | 18 % / 40 % / 92 % of the screen | estimated — `MapTokens.sheetSnapSizes` |
| Map pins | Pin size / picture size | 56 / 52 dp, 2 dp frame; the same for every member, no enlargement when selected | observed in the reference app's resources (64 / 56 dp), then 8 dp smaller and a 2 dp frame by the owner's request — `Sizes.marker*` |
| Map pins | Paused members | the signed-in person's own pin stays on the map at their last known place, kept only on this phone (never published), in the red frame (a group is red only when every member in it is paused; with one sharing member it stays green); other paused members are not drawn (no location is kept for them) and appear only in the People list | owner's rule; the last place is kept on the phone only, as a privacy choice |
| Map pins | Frame colour | green while the member shares location, red while sharing is paused, the signed-in person's own pin included (no extra ring); the same colour on the frame, the tip and the side arrow | owner's rule — `BorderColors.markerSharing / markerPaused` |
| Map pins | Body shape | squircle, corner 24 dp, white frame, 8 dp pointer | observed (shape), estimated (exact radius) — `Radii.marker` |
| Map pins | Extras (halo, live pulse, low-battery dot, dimming, speeding colour) | none: every member has the same pin; only the frame colour changes | owner's rule (all pins look the same) |
| Map pins | Cluster | pins within 56 px on screen merge; self first; centroid placement; count badge | observed (clusters exist, with centroid and "contains me"), estimated (radius) — `MapTokens.clusterRadiusPx` |
| Map pins | Fan-out | from zoom 18 a cluster of up to 6 spreads on a 44 px circle | estimated — `MapTokens.fanZoom/fanMaxMembers/fanRadiusPx` |
| Map pins | Off-screen members | same squircle pin as on the map at half its height (32 dp, 28 dp picture, 2 dp frame), on the real screen border (sides, top, bottom) on the line from the middle of the screen to the member, with an arrow; overlapping ones merge into one with a count; tap goes to the member or fits the group; the pin fades out over 56 px while this one fades in; both are drawn below every button, menu and sheet and never react to them (they pass behind) | per the owner's description of the reference app (not found in its code), estimated values — `Sizes.edge*`, `EdgeProjection` |
| Map camera | Framing the circle | frames the biggest group of members within 100 km of each other (not forced to include me) | observed (reference app frames the biggest cluster), estimated (100 km) — `MapTokens.groupLinkMeters` |
| Map camera | Glide | 600 ms ease-in-out on focus, recenter and cluster tap; first framing jumps | estimated — `MotionDurations.mapMove` |
| Map pins | Entry / swap / slide | scale-in 280 ms (ease-out-back); cluster swap 180 ms; slide to a new fix 0.6–2 s (0.6 s + 2 ms per metre) | observed (pins animate and it can be turned off), estimated (values) — `MotionDurations`, `MapTokens.pinSlideMillisPerMeter` |
| Photo | Profile photo max size | 512 px, JPEG 80 | estimated — `DevicePhotoPicker` |

## Controls and layout (estimated from the reference app's public layout)

- Home has a floating bottom nav over the map: five round glass buttons with only an icon (no text): **Location, Feed (check-ins), Search, Connections, Profile** (the user's avatar, with the first and last name initials when there is no photo; opens profile and settings). Feed and Search are placeholders for now; Connections opens the map's own sheet fully (People / Places) instead of a separate screen. Driving, Safety (emergency contacts, crash detection) and Membership (plans) were removed from the app.
- Location tab: full-screen map; top row has the **circle switcher** pill
  (left) and the **location sharing** on/off switch (right). The switch does
  only four things: changes the status, changes the button, shows a centered
  "sharing on / off" notice, and turns the pin frame green or red. Above the sheet:
  **Check in** (left), **Recenter** and **map type** (right).
- Android Quick Settings has a **Share location** tile with the same switch.
- Draggable sheet with **People / Places**, opening closed (one row) and
  expanding to the full list. Tapping a person (row or pin) focuses the map
  and shows their details with **History** and **Directions** (or **Check
  in** for yourself).
- Settings: profile row, circle settings (Circle management, Smart
  notifications, Location sharing), universal settings (Account, Drive
  detection, Distance units, Privacy & security, About, Log out).

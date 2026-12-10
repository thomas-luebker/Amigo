# Platform matrix

| Target | Current route | Validation |
| --- | --- | --- |
| iPhone | iOS app, deployment target 17.0 | iPhone 17 on the iOS 27.2 simulator. See the [Duo initiative](initiatives/IPHONE_DUO.md) for keyboard results. |
| iPhone Duo | The iOS app uses fold APIs from iOS 27.1 onward | 0.8.0 ran on the outer display and passed layout tests with injected divisions. Native hinge and resize checks remain in the [Duo initiative](initiatives/IPHONE_DUO.md). |
| iPad | iPadOS app on the iOS target | An iPad mini (A20 Pro) on the 27.2 simulator ran the conventional keyboard and the injected fold tests. Simulator migration blocked the earlier 26.5 run. |
| Apple Silicon Mac | Designed for iPad distribution | [Existing Mac support](MACOS.md). A native macOS target is outside the Duo change. |
| Apple TV | Experimental tvOS branch | Native controller, file import and playback validation are open. |
| Vision Pro | Native visionOS evaluation | Compatibility distribution and a native target need separate testing. |

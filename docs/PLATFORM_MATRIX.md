# Platform matrix

| Target | Current route | Validation |
| --- | --- | --- |
| iPhone | iOS app, deployment target 17.0 | iPhone 17 on the iOS 27.2 simulator. See the [Duo initiative](initiatives/IPHONE_DUO.md) for keyboard results. |
| iPhone Duo | The iOS app uses fold APIs from iOS 27.1 onward | Built on iOS 27.2 and launched on the outer display. The remaining posture checks are tracked in the [Duo initiative](initiatives/IPHONE_DUO.md). |
| iPad | iPadOS app on the iOS target | The iPadOS 26.5 launch is blocked in Simulator migration. A clean 27.2 iPad is a second validation target. |
| Apple Silicon Mac | Designed for iPad distribution | [Existing Mac support](MACOS.md). A native macOS target is outside the Duo change. |
| Apple TV | Experimental tvOS branch | Native controller, file import and playback validation are open. |
| Vision Pro | Native visionOS evaluation | Compatibility distribution and a native target need separate testing. |

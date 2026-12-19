// Controls & Help: in-app quick reference for touch gestures, Pencil,
// controllers, and file locations. The most-asked question ("how do I
// right-click?") should never need a trip to Reddit. Content mirrors
// docs/USER_GUIDE.md — keep the two in sync.

import SwiftUI

struct HelpPanel: View {
    let onDone: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Button(action: onDone) { Label("Back", systemImage: "chevron.left") }
                    .buttonStyle(.plain)
                Spacer()
                Text("Controls & Help").font(.headline)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    MenuRow(icon: "stethoscope", title: "Why won't it boot? Check my setup…") {
                        BootCheckPresenter.shared.present()
                    }

                    section("Getting started")
                    row("1.circle", "Amigo boots the free AROS ROM: fine for Workbench software, but most original floppy games need a real Kickstart ROM")
                    row("2.circle", "Add your ROM: Import Files…, drag it onto the screen, or Files › Amigo › Kickstarts")
                    row("3.circle", "Then SELECT it under Kickstart ROM… — importing alone leaves AROS active")
                    row("4.circle", "Machine…: A500 preset for most floppy games, A1200 for AGA and WHDLoad, RTG + Net for Workbench")
                    row("5.circle", "Disk button (bottom right) › DF0 › your ADF. Save the whole setup under Configurations…")

                    section("Disk not booting?")
                    row("memorychip", "Kickstart ROM… shows AROS checked → pick your ROM. A ROM file is 256 KB or 512 KB; Amiga Forever ROMs need rom.key beside them")
                    row("cpu", "Insert-disk hand comes back after reading → the machine is wrong for the game: try the A500 preset")
                    row("opticaldiscdrive", "Data disk, disk 2, or a blank? Boot disk 1 or a Workbench first. Timing-sensitive disks like 1× floppy speed")
                    row("book", "Full guide with the games, hard-drive and CD32 walkthroughs: github.com/thomas-luebker/Amigo › docs › USER_GUIDE.md")

                    section("Touch — trackpad style (default)")
                    row("hand.draw", "Slide anywhere to move the pointer")
                    row("hand.tap", "Tap = left click · two-finger tap = right click")
                    row("hand.point.up.left", "Tap, touch again & drag — or hold still, then drag — to drag with the left button held (move icons, draw, select)")
                    row("arrow.up.and.down", "Two-finger slide = scroll")

                    section("1:1 Mouse (gear menu toggle)")
                    row("cursorarrow.rays", "Pointer jumps to your finger; touching holds the left button")
                    row("hand.point.up.braille", "Second finger: rest = right button · slide = scroll")
                    row("exclamationmark.circle", "Exact positioning needs Kickstart 2.0+; on 1.3 your finger drags the pointer instead")

                    section("Apple Pencil")
                    row("pencil.tip", "Touch = left button · double-tap = right click (Pencil 2 & Pro)")
                    row("pencil.and.outline", "Hover moves the pointer without clicking (M2 or newer iPad) · squeeze = right click (Apple Pencil Pro only)")
                    row("pencil.tip.crop.circle", "Pencil Pressure (Input menu): paint programs that read tablet pressure, such as Deluxe Paint, follow the tip force · needs a restart to take effect")
                    row("cable.connector", "Serial Tablet (Input menu): the Pencil becomes a Wacom on the serial port for TVPaint and other programs that drive a tablet directly")

                    section("Keyboard & overlays")
                    row("keyboard", "Keyboard, F-keys, Numpad and Virtual Joystick live in the gear menu › Input & Overlays")
                    row("keyboard.badge.ellipsis", "Keyboard: Amiga or Apple — the Apple one is the standard iOS keyboard with a row for Esc, Ctrl, Amiga, cursor and F-keys")
                    row("rectangle.bottomthird.inset.filled", "Keyboard Style: see-through overlay (default) or the screen above the keyboard — great in portrait; Picture: Fit keeps proportions")
                    row("shift", "Shift / Ctrl / Alt / Amiga keys latch: tap the modifier, then the key")
                    row("arrowkeys", "Cursor keys type normally — showing the Virtual Joystick turns them (plus right Ctrl) into joystick port 2")
                    row("circle.lefthalf.filled", "The slider in the menu sets overlay transparency")

                    section("Game controllers")
                    row("gamecontroller", "Pair in iOS Settings › Bluetooth or plug into USB-C, then pick a port in Game Controller — Xbox, PlayStation, Switch Pro and MFi pads all work")
                    row("button.horizontal.top.press", "CD32 pad mode for CD32 titles; optional autofire")

                    section("Hardware")
                    row("desktopcomputer", "Magic Keyboard, trackpads and Bluetooth mice work directly")
                    if UIDevice.current.userInterfaceIdiom == .phone {
                        row("computermouse", "Mouse on iPhone: pair it under iOS Settings › Accessibility › Touch › AssistiveTouch › Devices and turn AssistiveTouch on. Amigo then moves the Amiga pointer with the mouse")
                    }

                    section("Your files (Files app · On My iPad › Amigo)")
                    row("folder", "Kickstarts — ROM files · Floppies — ADF/ADZ/DMS/IPF, also ZIP/LHA/LZX/7z · HardDrives — HDF · CDs — CUE/CCD/MDS/NRG/ISO · Configuration — saved setups")
                    row("opticaldisc", "CD32: put the CD32 Kickstart (+ extended ROM) in Kickstarts, drop a CD image in CDs, then CD-ROM menu › Switch to CD32 console")
                }
                .padding(.vertical, 4)
            }
            .frame(maxHeight: 480)
        }
    }

    private func section(_ title: String) -> some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.white.opacity(0.6))
            .textCase(.uppercase)
            .padding(.top, 4)
    }

    private func row(_ icon: String, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: icon)
                .frame(width: 22)
                .foregroundStyle(.red)
            Text(text).font(.footnote)
        }
    }
}

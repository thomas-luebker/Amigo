# Amigo Quickstart

Start with the built-in AROS ROM, boot a floppy game, or open a Workbench hard drive. Pick the path that matches what you want to run.

[Try Amigo](#try-amigo) · [Play a floppy game](#play-a-floppy-game) · [Boot a hard drive](#boot-a-hard-drive) · [Play a CD32 disc](#play-a-cd32-disc) · [Fix a boot problem](#fix-a-boot-problem)

<a name="2-what-the-built-in-aros-rom-does-and-does-not-do"></a>

## Try Amigo

[Install Amigo from the App Store](https://apps.apple.com/app/id6792285150) and open it. Amigo uses the included AROS replacement ROM on first launch. You can try the controls right away. Tap to click and use two fingers to right-click.

Amigo runs on iPhone, iPad, Apple Vision Pro and Apple Silicon Macs. For file access on a Mac, see the [Mac guide](MACOS.md).

Original Kickstart ROMs, AmigaOS and games are supplied separately. Use software and ROMs you have permission to use.

<a name="4-getting-files-into-amigo"></a>

## Import your files

1. Open the gear menu and choose **Import Files…**. On iPhone or iPad you can also place the files in their matching folders in **Files → On My iPhone/iPad → Amigo**. Put ROMs in `Kickstarts`, floppy images in `Floppies`, hard-drive images in `HardDrives` and disc images in `CDs`.
2. Open **Kickstart ROM…** in the gear menu and select the ROM you imported. A check mark identifies the active ROM. If you use encrypted Amiga Forever ROMs, put their matching `rom.key` in `Kickstarts` too.

<a name="3-which-kickstart-which-machine"></a>
<a name="path-a--a-floppy-game-adf"></a>

## Play a floppy game

1. Pick the machine and ROM for the game. For most older titles, choose **Machine… → A500** and **Kickstart 1.3**. For an AGA title, start with **A1200** and an **A1200 Kickstart 3.0 or 3.1** ROM.
2. Tap the disk button, select the boot floppy image and insert it in **DF0**. For a multi-disk game, start with disk 1.
3. Open **Input & Overlays → Virtual Joystick** for on-screen controls. For a paired controller, choose **Joystick Port** in **Game Controller…**.

<a name="path-b--a-hard-drive-game-pack-whdload-ags"></a>
<a name="path-c--workbench-and-applications"></a>

## Boot a hard drive

1. Get a bootable `.hdf`. You can make one with [Amiga Imager on your Mac](https://amiga-imager.com/) by choosing an emulator build. For a ready-made games and demos setup, see the [AmigaVision iPhone and iPad guide](https://amiga.vision/download/ios).
2. Import the HDF and select the Kickstart required by that image. For Workbench, use a ROM that matches the installed AmigaOS and machine. For a distribution, follow its own requirements.
3. Choose a matching preset in **Machine…**. **A1200 Turbo** is a starting point for many WHDLoad setups. **RTG + Net** is useful for an image already configured for a graphics card. Match any CPU or graphics settings specified when the image was built.
4. Open **Hard Drives…**, attach the HDF, then choose **Reset** to boot it.

The [Workbench 3.2.3 screenshot on the Amigo site](https://amigo.amiga-imager.com/#build-an-image) shows an image built with Amiga Imager. On Mac, the standard workflow is to build the HDF in Amiga Imager and attach it in Amigo.

<a name="path-d--cd32"></a>

## Play a CD32 disc

1. Add the CD32 Kickstart and extended ROM to `Kickstarts` and the disc image to `CDs`.
2. Choose **CD-ROM & CD32 Console… → Switch to CD32 console…**, then insert the disc from the same panel.
3. In **Game Controller…**, select CD32 pad mode for the extra buttons.

<a name="9-saving-what-you-built"></a>

## Save your setup

Open **Configurations…** and save a named setup for each machine you use. A configuration remembers the machine and the media it uses. **Save States…** captures a running session and needs a matching machine configuration when you restore it.

<a name="11-when-it-does-not-boot"></a>

## Fix a boot problem

Open **Controls & Help → Why won't it boot?**. Amigo checks the selected ROM, machine and media and shows what to check next.

- **A floppy returns to the insert-disk screen.** Check that the intended Kickstart is selected and disk 1 is in DF0. An older floppy game may need the A500 preset. If it stalls while loading, try floppy speed **1×**.
- **An imported file is missing.** Check that it is in the right folder. After importing a ROM, select it in **Kickstart ROM…**.
- **A hard drive reaches a black screen.** Check whether the image expects an RTG graphics card or a different CPU. Match its requirements before resetting.

See the [full user guide](USER_GUIDE.md) for ROM versions, supported formats, controls, networking and iCloud. If you're still stuck, copy the setup report and include it in a [GitHub issue](https://github.com/thomas-luebker/Amigo/issues).

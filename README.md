# Linux on the iPad mini 1 GSM (A1454)

A 2012 iPad that Apple stopped updating in 2019, running **Linux 6.12 with a touch desktop**. It is started from a **Windows PC**, and iOS stays on the iPad.

<p align="center">
  <img src="docs/images/desk-screen.png" width="32%" alt="Desk screen app on the iPad: a large clock, the weather and a to-do list">
  <img src="docs/images/debian-browser.png" width="32%" alt="NetSurf browser on the iPad showing the Wikipedia page about the iPad Mini">
  <img src="docs/images/first-start.jpg" width="28.4%" alt="Photo of the iPad after its first Linux start">
</p>
<p align="center"><em>Left: the desk screen app on Debian 13, with a test city and test list. Middle: Wikipedia in the NetSurf browser. Both are screenshots taken on the iPad. Right: photo of the first start, 26 December 2026.</em></p>

## What this project is

The Linux port itself is the work of [Project Cascadia](https://github.com/rzxvx/Project-Cascadia) and of [felipelpmelo](https://github.com/felipelpmelo/Project-Cascadia), who added the A1454. This repository does not claim their work. It adds:

- **A second report on a real A1454.** I found only one before, from October 2026.
- **The Murata Wi-Fi and Bluetooth module.** The port documents TDK and USI modules. This iPad has a Murata one. It works for Wi-Fi with Apple's `borg-m-ms.txt` file. I found no earlier report of it.
- **A way to do it from Windows**, with a small VMware machine for the USB part.
- **A start from iOS 9.3.6 with the Carbon jailbreak only**, without the riskier "iocaste" package.
- **Two desktops added while Linux is running**, without building or starting it again: a small Alpine one, and **Debian 13** with a Wi-Fi menu, a browser and tools to build your own apps on the iPad.

## What works

Tested on one iPad mini 1 A1454, 32 GB, iOS 9.3.6, on 26 December 2026.

| Part | Result |
|---|---|
| Both processor cores, 470 MB memory | ✅ |
| Screen, on-screen keyboard, touch | ✅ |
| Wi-Fi (Murata module) | ✅ scans and connects |
| Speakers | ✅ |
| Battery level | ✅ |
| USB network and SSH | ✅ |
| Alpine desktop (XFCE) | ✅ about 1 minute for the first start, drawn by the processor |
| Debian 13 desktop (XFCE) | ✅ on the screen in about 40 seconds |
| Browser (NetSurf) | ✅ Wikipedia in 6.6 seconds; not for sites that need a lot of JavaScript |
| Building apps on the iPad | ✅ Python, and C with GTK 3 (example compiled in 11 seconds) |
| GNOME Web and similar browsers | ❌ their sandbox needs kernel namespaces, which this kernel does not have |
| Bluetooth, cameras, microphone, graphics chip | ⚪ not tested here |
| Mobile data | ❌ no driver |
| Linux on the iPad's own storage, or starting without a PC | ❌ not on this model |

## How it works

```
iOS 9.3.6 + Carbon jailbreak
   │  kloader starts a patched first loader (iBSS)
   ▼
DFU mode ── the VMware machine takes over the USB connection
   │  patched second loader (iBEC), then Linux
   ▼
Alpine Linux in memory ── cable ── Alpine or Debian desktop, stored in the VMware machine
```

Linux runs in memory only. Holding Power + Home for 10 seconds brings iOS back.

**Start here: [docs/GUIDE.md](docs/GUIDE.md).** Measurements and open questions: [docs/RESULTS.md](docs/RESULTS.md).

## Build your own apps

Debian brings Python, GCC, GTK, Git and two editors, Thonny and Geany. Three apps are in [`apps/`](apps):

- [`desk.py`](apps/desk.py): **a desk screen** with a clock, the weather for your city and a to-do list, made for touch. It uses under 1% of the processor and about 26 MB of memory.
- [`hello.py`](apps/hello.py): clock, battery, memory and a button to tap, in Python
- [`hello.c`](apps/hello.c): a window with a button, in C

```bash
python3 desk.py
python3 hello.py
gcc hello.c -o hello-c $(pkg-config --cflags --libs gtk+-3.0) && ./hello-c
```

## More pictures

<p align="center">
  <img src="docs/images/debian-app.png" width="32%" alt="Debian 13 desktop with a small Python app showing the time, battery and memory">
  <img src="docs/images/desktop-terminal.png" width="32%" alt="Alpine XFCE desktop with a terminal showing Apple iPad mini (iPad2,6)">
  <img src="docs/images/text-system.png" width="32%" alt="Alpine Linux text system with the on-screen keyboard">
</p>
<p align="center"><em>Debian desktop with the first example app, Alpine desktop, and the text system Linux starts with.</em></p>

## Risks

- The jailbreak changes iOS. If it goes wrong, the iPad may need a restore.
- After a restore, Apple has to activate the iPad again. Its servers now refuse some old cellular models. I found no report about this one, good or bad.
- Only for iPads you own. This project does not help with Activation Lock.
- It was tested on **one** iPad. No warranty.

## What is not in here

No Apple files, no jailbreak and no `kloader`. The scripts download them from their original places and check them. Per-device data and keys are never stored.

## Credits

- [rzxvx](https://github.com/rzxvx/Project-Cascadia) and the Project Cascadia contributors: the Linux port, drivers and tools
- [felipelpmelo](https://github.com/felipelpmelo/Project-Cascadia): the A1454 / P106 support this build uses
- [teutekeune](https://github.com/teutekeune/iBSSloader): the boot chain for the iPad mini 1
- [LukeZGD](https://github.com/LukeZGD/Legacy-iOS-Kit): Legacy iOS Kit, the source of the `kloader` file; winocm: kloader
- The authors of the Carbon jailbreak, and Alpine Linux, Debian, XFCE, NetSurf and pymobiledevice3

The scripts and texts here were written with the help of Claude, an AI assistant by Anthropic. The iPad, the jailbreak and the tests on the device are mine.

## Licence

GPL-2.0, like Project Cascadia. See [LICENSE](LICENSE).

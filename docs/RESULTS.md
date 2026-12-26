# Results

One device: iPad mini 1 GSM, A1454, `iPad2,6`, P106AP, 32 GB, iOS 9.3.6 (13G37), Murata module (`M=HEIN m=6.9 V=m`). Date: 26 December 2026.

| Item | Value |
|---|---|
| Source | felipelpmelo/Project-Cascadia `da75015c` |
| Kernel, system | Linux 6.12.0, Alpine 3.24.1 armhf |
| iBSS, iBEC, touch firmware | identical to the hashes from the first A1454 that booted |
| Project's own tests | all 35 test files pass |
| Host | Windows 11, VMware Player 17.6.3, Ubuntu 24.04 machine |
| Start | first try; 54 seconds from waiting for DFU until everything was sent |
| Memory | 470 MB in total; about 405 MB free as text system; 168 MB used with XFCE and a terminal |
| Desktop install | 337 packages, about 5 minutes over the cable |
| Battery | level reads correctly; charging from the PC's USB port is very slow |
| Debian | 13 (trixie) armhf, 1.8 GB with desktop and build tools; 65,290 packages offered for this chip |
| Wi-Fi | joined from the text system and from the Debian menu |
| Debian memory | about 155 MB in use with the desktop, 225 MB with NetSurf open on Wikipedia |

## Notes that may help others

- **State 8 after the iBEC upload** is open in [Cascadia issue 41](https://github.com/rzxvx/Project-Cascadia/issues/41), on an A1432 with iOS 9.3.6 and Carbon, from WSL2 and from Windows itself. The same iOS version and jailbreak worked here through VMware. In the DFU standard, state 8 means "waiting for a USB reset", so the reset may not reach the iPad on those hosts. This is a guess, not proven.
- **iocaste is not needed** for this route, at least on this iPad.
- **Copying the kernel source without `.git`** makes the patch step report success and change nothing. The later check for required symbols catches it.
- **Debian from the running Alpine system:** stop Alpine's `dbus-daemon` first. Otherwise NetworkManager is refused by the old message bus and quits.
- **Debian's udev renames `wlan0`** to `wlx...` here, because the port uses a made-up MAC address. The setup turns that off.
- **WebKit browsers do not start:** `bwrap: Creating new namespace failed`. The kernel has no namespaces. I kept the sandbox on and use NetSurf.
- **The clock starts wrong, but runs well.** Without a real-time clock driver, Linux starts with the time the system was built. It has to be set after every start. Measured over 25 seconds, it then ran about 0.1% slow. (An earlier version of this page said it lost 6 minutes in 40. That was wrong.)

## Open

- The scripts are cleaned-up versions of the commands that were run. The parts that need a new build, a new machine or a fresh start of the iPad have not been run again from zero in this form.
- Bluetooth, cameras, microphone and the graphics chip are untested here.
- Going back to iOS with Power + Home comes from the Cascadia guide. It had not been tried on this iPad when this was written.

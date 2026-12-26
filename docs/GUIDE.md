# Guide: Linux on an iPad mini 1 GSM (A1454) from a Windows PC

Read the risks in the [README](../README.md#risks) first. Every script is in [`scripts/`](../scripts) and runs in Git Bash.

## What you need

- iPad mini 1 **A1454** (`iPad2,6`, P106) on **iOS 9.3.6**, battery above 50%, a cable that carries data
- Windows 10 or 11 with iTunes (for the driver), Docker Desktop, VMware Player, Git Bash, Python 3
- `pip install pymobiledevice3 pillow`
- About 20 GB of free space

Check the model first: `pymobiledevice3 lockdown info` must say `"ProductType": "iPad2,6"`. The A1432 and A1455 need other files. Do not use these on them.

## 1. Prepare the PC (the iPad is only read)

```bash
scripts/read-ipad-info.sh   # Wi-Fi module maker and touch calibration
scripts/build.sh            # downloads and builds everything in Docker
scripts/make-vm.sh          # the small Ubuntu machine that talks to the iPad
```

`build.sh` must print `ok: ... reproduces the reference byte for byte` three times. If it does not, stop.

## 2. Jailbreak (changes iOS)

1. Sign out of iCloud, set Auto-Lock to Never.
2. In Safari on the iPad open `carbon.sep.lol` and tap **Run**. Try again if it only reloads or restarts.
3. When Cydia appears, install **OpenSSH** from it.
4. Change the public default password (`alpine`):

   ```bash
   pymobiledevice3 usbmux forward 2222 22 &
   ssh -t -p 2222 -o HostKeyAlgorithms=+ssh-rsa root@127.0.0.1 "passwd; passwd mobile"
   ```
5. Let this PC log in with its key:

   ```bash
   ssh -p 2222 -o HostKeyAlgorithms=+ssh-rsa root@127.0.0.1 \
     "mkdir -p /var/root/.ssh; cat >> /var/root/.ssh/authorized_keys; chmod 700 /var/root/.ssh; chmod 600 /var/root/.ssh/authorized_keys" < ~/.ssh/ipad_linux.pub
   ```

This jailbreak ends at every restart of the iPad. Run Carbon again before each start of Linux. The "iocaste untether" makes it permanent, but a mistake while installing it can force a restore. It was **not** needed here.

## 3. Start Linux

Close iTunes and 3uTools, then:

```bash
scripts/start-linux.sh
```

Press **Home** once when the screen goes dark. The first start here took about a minute. Hold **Power + Home** for 10 seconds to go back to iOS.

On the iPad: `wifi scan`, `wifi connect "NAME" "PASSWORD"`, `speaker-test -t sine -l 1`.

## 4. A desktop (optional)

Linux must be running on the iPad. Both desktops can be installed next to each other. Start one at a time.

### Debian 13: more apps, Wi-Fi menu, browser, tools to build apps

```bash
scripts/setup-debian.sh Asia/Kolkata   # once, about 10 minutes; use your own time zone
scripts/debian-on.sh                   # every time
```

- Tap = click. The keyboard button is next to the clock, the Wi-Fi menu is the network icon.
- The globe opens NetSurf. It is light and good for reading, not for sites like YouTube.
- More apps: `apt update`, then `apt install NAME`.
- The apps are in `/root/apps`. **Desk screen** also has an icon on the desktop. Tap the city to choose yours: only the city is sent to [Open-Meteo](https://open-meteo.com), a free weather service.
- Everything runs as root and there is no password. Do not use it for anything private.

### Alpine: smaller

```bash
scripts/setup-desktop.sh    # once, about 340 packages
scripts/desktop-on.sh       # every time
```

Both desktops live in the Ubuntu machine and reach the iPad over the cable. The iPad's own storage is not used.

## If it does not work

| What you see | What to do |
|---|---|
| Windows does not see the iPad | Another cable or port. Unlock the iPad and tap Trust. |
| OpenSSH accepts the connection but says nothing | Wait. Its first start took 35 seconds here while it made its keys. |
| `no matching host key type` | The iPad's OpenSSH is old. Add `-o HostKeyAlgorithms=+ssh-rsa`. |
| `requested symbols missing` while building | The Linux source was copied without its `.git` folder, so the patches changed nothing. |
| Linux starts but the machine has no network to it | `linux-modules-extra` is missing in the machine. |
| The network icon has a red X on Debian | The Wi-Fi service did not start, or you have not joined a network yet. `nmcli device` in the terminal should list `wlan0`. |
| The clock is wrong | Linux starts with the time it was built at. `debian-on.sh` sets it from the PC. |
| Screen dark for more than 3 minutes | Hold Power + Home for 10 seconds. Never accept a restore in iTunes. |

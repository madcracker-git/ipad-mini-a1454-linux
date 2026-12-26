#!/usr/bin/env python3
"""My first app on the iPad: a battery, memory and clock panel you can tap."""
import time
import tkinter as tk

BAT = "/sys/class/power_supply/battery/"


def read(name):
    try:
        with open(BAT + name) as f:
            return f.read().strip()
    except OSError:
        return "?"


def memory():
    m = {}
    with open("/proc/meminfo") as f:
        for line in f:
            k, v = line.split(":")
            m[k] = int(v.split()[0]) // 1024
    return "%d of %d MB free" % (m["MemAvailable"], m["MemTotal"])


taps = 0


def tap():
    global taps
    taps += 1
    button.config(text="Tapped %d times" % taps)


def refresh():
    clock.config(text=time.strftime("%H:%M:%S"))
    battery.config(text="Battery %s%%  (%s)" % (read("capacity"), read("status")))
    mem.config(text="Memory " + memory())
    window.after(1000, refresh)


window = tk.Tk()
window.title("My iPad app")
window.geometry("600x520+80+220")
window.configure(bg="#12303b")
big = {"bg": "#12303b", "fg": "white"}
clock = tk.Label(window, font=("DejaVu Sans", 54, "bold"), **big)
battery = tk.Label(window, font=("DejaVu Sans", 20), **big)
mem = tk.Label(window, font=("DejaVu Sans", 20), **big)
button = tk.Button(window, text="Tap me", font=("DejaVu Sans", 24), command=tap, bg="#2aa1b3", fg="white", height=2)
clock.pack(pady=(40, 15))
battery.pack(pady=5)
mem.pack(pady=5)
button.pack(pady=35, fill="x", padx=60)
refresh()
window.mainloop()

#!/usr/bin/env python3
"""Desk screen for the iPad mini 1: clock, weather and a to-do list, made for touch.

Run:      python3 desk.py              (full screen; the X at the top right closes it)
Settings: ~/.config/desk-screen.json   (city and to-do list, nothing else)

Weather: open-meteo.com, free and without an account. Only the city name you type
and that city's position are sent there. Python standard library only.
"""
import email.utils
import json
import os
import queue
import subprocess
import threading
import time
import tkinter as tk
import urllib.parse
import urllib.request

# ---- change these to make it yours -------------------------------------------------
BG, CARD, TEXT, SOFT, ACCENT = "#0f1c24", "#182a35", "#f2f6f8", "#8fa6b2", "#35b6c9"
FONT = "DejaVu Sans"
WEATHER_EVERY = 30 * 60        # seconds
ROWS = 6                       # to-do lines on one page
# --------------------------------------------------------------------------------------

STORE = os.path.expanduser("~/.config/desk-screen.json")
BATTERY = "/sys/class/power_supply/battery/"
KINDS = {0: ("sun", "Clear"), 1: ("part", "Mostly clear"), 2: ("part", "Partly cloudy"), 3: ("cloud", "Cloudy"),
         45: ("fog", "Fog"), 48: ("fog", "Fog")}


def kind(code):
    """Weather code (WMO) -> picture and words."""
    if code in KINDS:
        return KINDS[code]
    if 71 <= code <= 77 or code in (85, 86):
        return "snow", "Snow"
    if code >= 95:
        return "storm", "Thunderstorm"
    if 51 <= code <= 57:
        return "rain", "Drizzle"
    if 61 <= code <= 67 or 80 <= code <= 82:
        return "rain", "Rain"
    return "cloud", "Cloudy"


def load():
    try:
        with open(STORE, encoding="utf-8") as f:
            d = json.load(f)
    except (OSError, ValueError):
        d = {}
    todo = [[str(t), bool(done)] for t, done in d.get("todo", [])]
    return {"city": d.get("city"), "todo": todo}


def save(data):
    """Write to a second file first, so that a power cut never leaves half a list."""
    os.makedirs(os.path.dirname(STORE), exist_ok=True)
    with open(STORE + ".new", "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
        f.flush()
        os.fsync(f.fileno())
    os.replace(STORE + ".new", STORE)


def get(url, **args):
    """JSON from the web, and the server's time."""
    with urllib.request.urlopen(url + "?" + urllib.parse.urlencode(args), timeout=20) as r:
        stamp = r.headers.get("Date")
        return json.load(r), email.utils.parsedate_to_datetime(stamp).timestamp() if stamp else None


def find_city(name):
    d, _ = get("https://geocoding-api.open-meteo.com/v1/search", name=name, count=1)
    if not d.get("results"):
        raise ValueError("City not found: " + name)
    c = d["results"][0]
    return {"name": c["name"], "country": c.get("country", ""), "lat": c["latitude"], "lon": c["longitude"]}


def fetch_weather(city):
    return get("https://api.open-meteo.com/v1/forecast", latitude=city["lat"], longitude=city["lon"],
               current="temperature_2m,apparent_temperature,weather_code,is_day",
               daily="weather_code,temperature_2m_max,temperature_2m_min", timezone="auto", forecast_days=4)


def fix_clock(server):
    """This Linux starts with the time it was built at. Take the weather server's time if we are off."""
    if server and abs(time.time() - server) > 3 and hasattr(time, "clock_settime"):
        try:
            time.clock_settime(time.CLOCK_REALTIME, server)
        except OSError:
            pass                                   # not root: leave the clock alone


def read(path):
    try:
        with open(path) as f:
            return f.read().strip()
    except OSError:
        return ""


def draw(c, what, s, day=True):
    """A simple weather picture on canvas c, s pixels wide."""
    c.delete("all")
    u = s / 100

    def dot(x, y, r, col):
        c.create_oval((x - r) * u, (y - r) * u, (x + r) * u, (y + r) * u, fill=col, outline=col)

    def cloud(col, dy=0):
        for x, y, r in ((34, 60, 17), (52, 48, 22), (70, 60, 16)):
            dot(x, y + dy, r, col)
        c.create_rectangle(34 * u, (55 + dy) * u, 70 * u, (76.5 + dy) * u, fill=col, outline=col)

    sun, grey = ("#ffc83d" if day else "#dfe6ee"), "#c9d6de"
    if what == "sun":
        dot(50, 50, 30, sun)
        if not day:
            dot(63, 40, 25, c["bg"])               # a moon
    elif what == "part":
        dot(64, 36, 22, sun)
        cloud(grey, 8)
    elif what == "fog":
        for y in (32, 47, 62, 77):
            c.create_line(18 * u, y * u, 82 * u, y * u, fill=grey, width=6 * u, capstyle="round")
    else:
        cloud("#8d9ca6" if what == "storm" else grey, -12)
        if what in ("rain", "storm"):
            for x in (36, 52, 68):
                c.create_line(x * u, 74 * u, (x - 6) * u, 90 * u, fill="#4aa8ff", width=5 * u, capstyle="round")
        if what == "snow":
            for x, y in ((36, 80), (52, 88), (68, 80)):
                dot(x, y, 4, "white")
        if what == "storm":
            c.create_polygon([p * u for p in (54, 62, 42, 82, 51, 82, 46, 98, 64, 76, 54, 76, 60, 62)], fill="#ffc83d")


class Keyboard(tk.Frame):
    """A keyboard of our own: big keys, and always where it is needed."""
    PAGES = ("1234567890", "qwertyuiop", "asdfghjkl'", "zxcvbnm,.-")

    def __init__(self, root, title, done, text=""):
        super().__init__(root, bg="#0a141a", padx=6, pady=8)
        self.done, self.shift, self.keys = done, not text, []
        tk.Label(self, text=title, bg="#0a141a", fg=SOFT, font=(FONT, 15)).pack(anchor="w", padx=6)
        self.value = tk.StringVar(value=text)
        line = tk.Label(self, textvariable=self.value, bg=CARD, fg=TEXT, font=(FONT, 22), anchor="w", height=1,
                        width=1, padx=10, pady=8)
        line.pack(fill="x", padx=6, pady=(4, 8))
        # long text: show its end, where the typing happens
        self.value.trace_add("write", lambda *_: line.config(anchor="e" if len(self.value.get()) > 36 else "w"))
        for row in self.PAGES:
            f = tk.Frame(self, bg="#0a141a")
            f.pack(fill="x")
            for ch in row:
                b = self.key(f, ch, lambda ch=ch: self.add(ch))
                self.keys.append((b, ch))
        f = tk.Frame(self, bg="#0a141a")
        f.pack(fill="x")
        self.key(f, "Cancel", lambda: self.close(None))
        self.key(f, "Shift", self.toggle)
        self.key(f, "Space", lambda: self.add(" "), 3)
        self.key(f, "Delete", lambda: self.value.set(self.value.get()[:-1]))
        self.key(f, "OK", lambda: self.close(self.value.get().strip()), 1, ACCENT)
        root.bind("<Key>", self.typed)             # a real (Bluetooth) keyboard works too
        self.show()
        self.place(relx=0, rely=1, anchor="sw", relwidth=1)
        self.lift()

    def key(self, f, text, command, weight=1, bg=CARD):
        col = f.grid_size()[0]
        b = tk.Button(f, text=text, command=command, bg=bg, fg=TEXT, activebackground=ACCENT, activeforeground=TEXT,
                      font=(FONT, 20 if len(text) == 1 else 14), bd=0, highlightthickness=0, takefocus=0, width=1,
                      padx=0, pady=11)
        b.grid(row=0, column=col, sticky="nsew", padx=3, pady=3)
        f.grid_columnconfigure(col, weight=weight, uniform="k")
        return b

    def show(self):
        for b, ch in self.keys:
            b.config(text=ch.upper() if self.shift else ch)

    def toggle(self):
        self.shift = not self.shift
        self.show()

    def add(self, ch):
        if len(self.value.get()) < 60:
            self.value.set(self.value.get() + (ch.upper() if self.shift else ch))
        if self.shift and ch != " ":
            self.toggle()

    def typed(self, e):
        if e.keysym == "Return":
            self.close(self.value.get().strip())
        elif e.keysym == "Escape":
            self.close(None)
        elif e.keysym == "BackSpace":
            self.value.set(self.value.get()[:-1])
        elif e.char and e.char.isprintable() and len(self.value.get()) < 60:
            self.value.set(self.value.get() + e.char)

    def close(self, text):
        self.master.unbind("<Key>")
        self.destroy()
        self.done(text)


class Desk(tk.Tk):
    def __init__(self, fullscreen=True):
        super().__init__()
        self.title("Desk screen")
        self.configure(bg=BG)
        self.geometry("768x1024+0+0")
        if fullscreen:
            self.attributes("-fullscreen", True)
        self.data, self.inbox, self.keyboard = load(), queue.Queue(), None
        self.page, self.next_weather, self.busy, self.got = 0, 0.0, False, None
        self.build()
        self.protocol("WM_DELETE_WINDOW", self.quit_app)
        self.stay_on(True)
        self.show_todo()
        self.tick()

    # ---- the screen --------------------------------------------------------------------
    def label(self, parent, size, color=TEXT, bold=False, **kw):
        return tk.Label(parent, bg=parent["bg"], fg=color, font=(FONT, size, "bold" if bold else "normal"), **kw)

    def button(self, parent, text, command, size=16, color=TEXT, **kw):
        kw = {"padx": 14, "pady": 6, **kw}
        return tk.Button(parent, text=text, command=command, bg=parent["bg"], fg=color, bd=0, highlightthickness=0,
                         activebackground=CARD, activeforeground=color, font=(FONT, size), takefocus=0, **kw)

    def build(self):
        top = tk.Frame(self, bg=BG)
        top.pack(fill="x", padx=24, pady=(14, 0))
        self.status = self.label(top, 14, SOFT)
        self.status.pack(side="left")
        self.button(top, "✕", self.quit_app, 20, SOFT).pack(side="right")
        self.clock = self.label(self, 104, bold=True)
        self.clock.pack(pady=(0, 0))
        self.date = self.label(self, 24, SOFT)
        self.date.pack(pady=(0, 14))

        w = tk.Frame(self, bg=CARD, padx=20, pady=14)
        w.pack(fill="x", padx=24)
        now = tk.Frame(w, bg=CARD)
        now.pack(fill="x")
        self.icon = tk.Canvas(now, width=110, height=110, bg=CARD, highlightthickness=0)
        self.icon.pack(side="left")
        self.temp = self.label(now, 52, bold=True)
        self.temp.pack(side="left", padx=16)
        words = tk.Frame(now, bg=CARD)
        words.pack(side="left", fill="x", expand=True)
        self.city = self.button(words, "", self.ask_city, 19, ACCENT, padx=0, anchor="w")
        self.city.pack(fill="x")
        self.sky = self.label(words, 16, SOFT, anchor="w", justify="left", wraplength=300)
        self.sky.pack(fill="x")
        self.days = []
        row = tk.Frame(w, bg=CARD)
        row.pack(fill="x", pady=(10, 0))
        for i in range(3):
            row.grid_columnconfigure(i, weight=1, uniform="d")
            f = tk.Frame(row, bg=CARD)
            f.grid(row=0, column=i)
            pic = tk.Canvas(f, width=54, height=54, bg=CARD, highlightthickness=0)
            pic.pack(side="left")
            t = self.label(f, 15, justify="left")
            t.pack(side="left", padx=8)
            self.days.append((pic, t))

        head = tk.Frame(self, bg=BG)
        head.pack(fill="x", padx=24, pady=(18, 4))
        self.todo_title = self.label(head, 22, bold=True)
        self.todo_title.pack(side="left")
        self.button(head, "+ Add", self.ask_todo, 18, ACCENT).pack(side="right")
        self.more = self.button(head, "", self.next_page, 15, SOFT)
        self.more.pack(side="right")
        self.list = tk.Frame(self, bg=BG)
        self.list.pack(fill="both", expand=True, padx=24, pady=(0, 14))

    def tick(self):
        """Once a second: clock, status, finished downloads."""
        now = time.localtime()
        self.set(self.clock, time.strftime("%H:%M", now))
        self.set(self.date, time.strftime("%A, ", now) + str(now.tm_mday) + time.strftime(" %B %Y", now))
        cap, state = read(BATTERY + "capacity"), read(BATTERY + "status")
        net = "Wi-Fi on" if read("/sys/class/net/wlan0/operstate") == "up" else "Wi-Fi off"
        self.set(self.status, "   ".join(filter(None, (cap and "Battery %s%%%s" % (cap, " charging" if state == "Charging" else ""), net))))
        while not self.inbox.empty():
            self.inbox.get()()
        if not self.data["city"]:
            self.set(self.city, "Tap to choose your city")
        elif not self.busy and time.monotonic() >= self.next_weather:
            self.update_weather()
        self.after(1000 - int(time.time() * 1000) % 1000, self.tick)

    @staticmethod
    def set(widget, text):
        if widget["text"] != text:                 # redraw only what changed: the processor draws everything
            widget.config(text=text)

    # ---- weather -----------------------------------------------------------------------
    def work(self, job, ok, bad):
        """Run job outside the window's thread; ok or bad runs in it later."""
        def run():
            try:
                r = job()
            except Exception as e:                 # no network, bad answer: say so and go on
                self.inbox.put(lambda e=e: bad(e))
            else:
                self.inbox.put(lambda: ok(r))
        threading.Thread(target=run, daemon=True).start()

    def update_weather(self):
        self.busy, city = True, self.data["city"]
        self.set(self.city, city["name"] + (", " + city["country"] if city["country"] else ""))

        def ok(result):
            self.busy = False
            if city is self.data["city"]:          # not changed while loading
                d, server = result
                fix_clock(server)
                self.got, self.next_weather = time.time(), time.monotonic() + WEATHER_EVERY
                self.show_weather(d)

        def bad(_):
            self.busy, self.next_weather = False, time.monotonic() + 60
            old = "Last update " + time.strftime("%H:%M", time.localtime(self.got)) if self.got else "Is the Wi-Fi on?"
            self.set(self.sky, "No weather right now. " + old)

        self.work(lambda: fetch_weather(city), ok, bad)

    def show_weather(self, d):
        c, day = d["current"], d["daily"]
        what, words = kind(c["weather_code"])
        draw(self.icon, what, 110, bool(c["is_day"]))
        self.set(self.temp, "%.0f°" % c["temperature_2m"])
        self.set(self.sky, "%s, feels like %.0f°\nToday %.0f° to %.0f°" % (
            words, c["apparent_temperature"], day["temperature_2m_min"][0], day["temperature_2m_max"][0]))
        for i, (pic, t) in enumerate(self.days, 1):
            draw(pic, kind(day["weather_code"][i])[0], 54)
            name = time.strftime("%a", time.strptime(day["time"][i], "%Y-%m-%d"))
            self.set(t, "%s\n%.0f° / %.0f°" % (name, day["temperature_2m_max"][i], day["temperature_2m_min"][i]))

    def ask(self, title, done):
        if self.keyboard is None:
            def closed(text):
                self.keyboard = None
                if text:
                    done(text)
            self.keyboard = Keyboard(self, title, closed)

    def ask_city(self):
        self.ask("Your city", self.choose_city)

    def choose_city(self, name):
        def ok(city):
            self.data["city"], self.next_weather, self.busy = city, 0.0, False
            save(self.data)

        def bad(e):
            self.set(self.sky, str(e) if type(e) is ValueError else "Could not search. Is the Wi-Fi on?")
            self.next_weather = time.monotonic() + 6       # then show the old city's weather again

        self.set(self.sky, "Looking for %s ..." % name)
        self.work(lambda: find_city(name), ok, bad)

    # ---- to-do list ----------------------------------------------------------------------
    def show_todo(self):
        todo = self.data["todo"]
        pages = max(1, -(-len(todo) // ROWS))
        self.page %= pages
        left = sum(not done for _, done in todo)
        self.set(self.todo_title, "To do" + (" (%d)" % left if left else ""))
        self.set(self.more, "Page %d of %d" % (self.page + 1, pages) if pages > 1 else "")
        for w in self.list.winfo_children():
            w.destroy()
        if not todo:
            self.label(self.list, 17, SOFT).pack(anchor="w", pady=10)
            self.list.winfo_children()[0].config(text="Nothing to do. Tap + Add.")
        for i in range(self.page * ROWS, min(len(todo), (self.page + 1) * ROWS)):
            text, done = todo[i]
            f = tk.Frame(self.list, bg=CARD)
            f.pack(fill="x", pady=3)
            self.button(f, "✕", lambda i=i: self.remove(i), 15, SOFT, pady=8).pack(side="right")
            short = text if len(text) <= 38 else text[:36] + "…"
            b = self.button(f, ("✓  " if done else "○  ") + short, lambda i=i: self.flip(i), 18,
                            SOFT if done else TEXT, pady=8, anchor="w")
            if done:
                b.config(font=(FONT, 18, "overstrike"))
            b.pack(side="left", fill="x", expand=True)

    def next_page(self):
        self.page += 1
        self.show_todo()

    def ask_todo(self):
        self.ask("New to-do", self.add)

    def add(self, text):
        self.data["todo"].insert(0, [text, False])
        self.page = 0
        self.changed()

    def flip(self, i):
        self.data["todo"][i][1] = not self.data["todo"][i][1]
        self.changed()

    def remove(self, i):
        del self.data["todo"][i]
        self.changed()

    def changed(self):
        save(self.data)
        self.show_todo()

    # ---- the rest --------------------------------------------------------------------------
    @staticmethod
    def stay_on(on):
        """Keep the screen on while the desk screen is open."""
        for args in (("s", "off", "-dpms") if on else ("s", "on", "+dpms"),):
            try:
                subprocess.run(("xset",) + args, stderr=subprocess.DEVNULL, timeout=5)
            except (OSError, subprocess.TimeoutExpired):
                pass

    def quit_app(self):
        self.stay_on(False)
        self.destroy()


if __name__ == "__main__":
    Desk().mainloop()

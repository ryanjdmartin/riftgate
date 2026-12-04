#!/usr/bin/env python3
"""The phone watched while a test runs on it: the game's memory, the phone's heat and the frame
rate, read over adb every few seconds into a CSV (the to-do's MSAA measure on the Pixel). Nothing
on the phone is changed; the phone stays plugged in with USB debugging on.

  python3 tools/phone_watch.py [--every 10] [--minutes 60] [--out build/phone_watch] [--perf] [--meminfo]
  python3 tools/phone_watch.py summary build/phone_watch/<stamp>.csv [more CSVs] [--marks "09:26=battle,09:38=skirmish"]

Each sample reads:
  the game's memory from the kernel's counters (its /proc status, in MB): what it holds in RAM, the
    anonymous share of that (its heaps, where a native leak shows once written) and what is
    swapped out (Android swaps out a game left in the background: on the Pixel 9, 33 MB
    anonymous and 376 MB swapped);
  with --meminfo, Android's own count as well (dumpsys meminfo, in MB): the native heap's allocation
    (on Godot 4.7 the MSAA leak grew it about 170 MB every twenty seconds), EGL and GL mtrack (the
    driver's buffers), Graphics and the total PSS. It costs the game: Android has the game collect
    its garbage before it counts, then reads every one of the game's memory mappings, and on the
    Pixel 9 each read was a pop in the music and a frame of 70 to 110 ms (4 December). It is for a
    leak hunt, never for a frame rate;
  the frame rate over the last frames SurfaceFlinger holds for the game's SurfaceView (a second or
    two), its longest frame and the display's refresh;
  the game's CPU, from its /proc stat (100 is one core);
  the heat from the thermal HAL (skin, GPU, the big cores, the SoC, the battery, in C), the
    thermal status (0 none, 1 light, 2 moderate, 3 severe and up) and every throttle that is on;
  the battery's level and whether it charges;
  the AA mode the game has saved (run-as, so a debug build; nothing saved is the game's default,
    MSAA 4X).
Without --meminfo every read is the kernel's or the system's, and the game runs no code for one:
on the Pixel 9 a twenty-minute watch forced no garbage collection, and the untouched map held no
frame of 60 ms or more while the phone was cool (4 December).
A pid that goes or changes is written down with the crash buffer's tail. The game's own output
(godot and GodotApp in logcat) is copied beside the CSV, each sample asking logcat for the lines
since the last it copied: the copy carries on across adb restarting (as a build is installed) or
the cable pulled and put back, and is whole when the watch stops. --perf turns the debug build's
frame log on for the watch (PerfLog: the file files/perf_log, read as the game starts, so launch
the game after the watch begins) and off as it stops; the summary averages its lines in each
stretch: where a frame's time goes, the map's draw pass, each group of views' render, the draw
calls.

Stop a watch with ctrl-c. A Claude session on Windows that started one in the background stops it
by its python.exe's pid (taskkill /T): stopping the background task leaves python.exe running.
"""
import argparse
import csv
import datetime
import os
import re
import statistics
import subprocess
import sys
import time

PKG = "com.publabs.riftgate"
SENSORS = {"VIRTUAL-SKIN": "skin_c", "G3D": "gpu_c", "BIG": "big_c", "soc_therm": "soc_c", "battery": "battery_c"}
FIELDS = ["time", "elapsed_s", "pid", "aa_mode",
          "total_rss_mb", "anon_rss_mb", "swap_mb",
          "native_alloc_mb", "native_pss_mb", "egl_mb", "gl_mb", "graphics_mb", "total_pss_mb",
          "fps", "worst_frame_ms", "refresh_hz", "cpu_pct",
          "skin_c", "gpu_c", "big_c", "soc_c", "battery_c", "thermal_status", "throttle",
          "battery_pct", "charging", "event"]
LEAK_47 = 170.0 * 3   # MB a minute: the 4.7 leak, 170 MB every twenty seconds


def adb_path() -> str:
	if os.environ.get("ADB"):
		return os.environ["ADB"]
	for d in (os.environ.get("ANDROID_HOME", ""), os.path.expanduser("~/Library/Android/sdk"),
	          os.path.expanduser("~/Android/Sdk"), os.path.join(os.environ.get("LOCALAPPDATA", ""), "Android", "Sdk")):
		for exe in ("adb.exe", "adb"):
			p = os.path.join(d, "platform-tools", exe)
			if d and os.path.isfile(p):
				return p
	return "adb"


ADB = adb_path()


def sh(cmd: str, timeout: float = 30) -> str:
	"""One command in the phone's shell, its output ('' when it fails)."""
	try:
		r = subprocess.run([ADB, "shell", cmd], capture_output=True, timeout=timeout)
		return r.stdout.decode("utf-8", "replace").replace("\r", "")
	except Exception:
		return ""


def pid_of() -> str:
	out = sh("pidof " + PKG).split()
	return out[0] if out else ""


def mb(kb: int) -> float:
	return round(kb / 1024.0, 1)


def proc_memory(pid: str) -> dict:
	"""The game's memory from the kernel's counters, which the game runs no code for: what it holds
	in RAM, the anonymous share of that and what is swapped out."""
	row = {}
	for line in sh("cat /proc/%s/status" % pid).splitlines():
		for key, label in (("total_rss_mb", "VmRSS:"), ("anon_rss_mb", "RssAnon:"), ("swap_mb", "VmSwap:")):
			if line.startswith(label):
				nums = [int(x) for x in line[len(label):].split() if x.isdigit()]
				if nums:
					row[key] = mb(nums[0])
	return row


def meminfo() -> dict:
	"""Android's own count of the game's memory (--meminfo). It costs the game: Android has the game
	collect its garbage before it counts (a forced collection in the game's log at every read) and
	reads every one of the game's memory mappings: a pop in the music and a frame of 70 to 110 ms
	each read on the Pixel 9 (4 December)."""
	out = sh("dumpsys meminfo " + PKG)
	row = {}
	for line in out.splitlines():
		s = line.strip()
		for key, label in (("native", "Native Heap"), ("egl", "EGL mtrack"), ("gl", "GL mtrack")):
			if s.startswith(label) and not s.startswith(label + ":") and key + "_seen" not in row:
				nums = [int(x) for x in s[len(label):].split() if x.isdigit()]
				if nums:
					row[key + "_seen"] = True
					if key == "native":
						row["native_pss_mb"] = mb(nums[0])
						if len(nums) >= 3:   # ... Heap Size, Heap Alloc, Heap Free
							row["native_alloc_mb"] = mb(nums[-2])
					else:
						row[key + "_mb"] = mb(nums[0])
		m = re.match(r"Graphics:\s+(\d+)", s)
		if m:
			row["graphics_mb"] = mb(int(m.group(1)))
		m = re.search(r"TOTAL PSS:\s+(\d+)", s)
		if m:
			row["total_pss_mb"] = mb(int(m.group(1)))
	return {k: v for k, v in row.items() if not k.endswith("_seen")}


def layer_names() -> list:
	"""The game's SurfaceView layers in SurfaceFlinger, where Godot draws. Android 17 lists each
	as RequestedLayerState{<name> parentId=...}, the name with its window's hash in front
	("5601cd3 SurfaceView[...](BLAST)#119038"), and --latency answers to that whole name alone;
	earlier releases list the bare name."""
	names = []
	for line in sh("dumpsys SurfaceFlinger --list").splitlines():
		s = line.strip()
		if PKG not in s:
			continue
		m = re.match(r"RequestedLayerState\{(.*?) parentId=", s)
		name = m.group(1) if m else s
		if "SurfaceView[" in name and not name.startswith("Background") and name not in names:
			names.append(name)
	return sorted(names, key=lambda n: "(BLAST)" not in n)   # the buffer layer, which holds the frames, first


def layer_name() -> str:
	"""The game's SurfaceView layer whose frames SurfaceFlinger holds."""
	for name in layer_names():
		if "fps" in frame_rate(name):
			return name
	return ""


def frame_rate(layer: str) -> dict:
	out = sh("dumpsys SurfaceFlinger --latency '%s'" % layer).split("\n")
	row = {}
	try:
		period = int(out[0].strip())
		if period > 0:
			row["refresh_hz"] = round(1e9 / period)
	except (ValueError, IndexError):
		return row
	times = []
	for line in out[1:]:
		p = line.split()
		if len(p) == 3 and p[1].isdigit():
			t = int(p[1])   # the frame's actual present time, ns
			if 0 < t < (1 << 62):
				times.append(t)
	times.sort()
	if len(times) >= 10 and times[-1] > times[0]:
		row["fps"] = round((len(times) - 1) / ((times[-1] - times[0]) / 1e9), 1)
		row["worst_frame_ms"] = round(max(b - a for a, b in zip(times, times[1:])) / 1e6, 1)
	return row


_cpu = {"pid": "", "ticks": 0, "t": 0.0}


def cpu_pct(pid: str):
	out = sh("cat /proc/%s/stat" % pid).strip()
	try:
		rest = out[out.rindex(")") + 2:].split()
		ticks = int(rest[11]) + int(rest[12])   # utime and stime, the stat's fields 14 and 15
	except (ValueError, IndexError):
		return ""
	now = time.monotonic()
	pct = ""
	if _cpu["pid"] == pid and now > _cpu["t"]:
		pct = round((ticks - _cpu["ticks"]) / 100.0 / (now - _cpu["t"]) * 100.0)   # CLK_TCK 100
	_cpu.update(pid=pid, ticks=ticks, t=now)
	return pct


def thermal() -> dict:
	out = sh("dumpsys thermalservice")
	row = {}
	m = re.search(r"Thermal Status:\s*(\d+)", out)
	if m:
		row["thermal_status"] = int(m.group(1))
	live = out.split("Current temperatures from HAL:", 1)
	live = live[1] if len(live) > 1 else out
	temps, _, rest = live.partition("Current cooling devices from HAL:")
	for m in re.finditer(r"mValue=([-\d.]+), mType=-?\d+, mName=([^,}]+)", temps):
		key = SENSORS.get(m.group(2))
		if key and key not in row:
			row[key] = round(float(m.group(1)), 1)
	cooling = rest.split("Temperature static thresholds", 1)[0]
	on = ["%s=%s" % (m.group(2), m.group(1))
	      for m in re.finditer(r"CoolingDevice\{mValue=(\d+), mType=\d+, mName=([^}]+)\}", cooling) if int(m.group(1)) > 0]
	row["throttle"] = " ".join(on)
	return row


def battery() -> dict:
	out = sh("dumpsys battery")
	row = {}
	m = re.search(r"^\s*level:\s*(\d+)", out, re.M)
	if m:
		row["battery_pct"] = int(m.group(1))
	m = re.search(r"^\s*status:\s*(\d+)", out, re.M)
	if m:
		row["charging"] = "yes" if m.group(1) in ("2", "5") else "no"   # charging, or full on the cable
	return row


def saved_settings() -> dict:
	out = sh("run-as %s cat files/settings.cfg" % PKG)
	if "[display]" not in out:
		return {}
	aa = re.search(r'^aa_mode="?(\w+)"?', out, re.M)
	return {"aa_mode": aa.group(1) if aa else "msaa4"}


def crash_tail(path: str) -> None:
	try:
		r = subprocess.run([ADB, "logcat", "-d", "-b", "crash", "-t", "300"], capture_output=True, timeout=30)
		with open(path, "ab") as f:
			f.write(("\n==== %s ====\n" % datetime.datetime.now().strftime("%H:%M:%S")).encode())
			f.write(r.stdout)
	except Exception:
		pass


LOG_TAGS = ["-s", "godot:V", "GodotApp:V"]
STAMP = re.compile(r"\d\d-\d\d \d\d:\d\d:\d\d\.\d{3}")   # a logcat line's time, as -T takes it


def phone_clock() -> str:
	"""The phone's clock as logcat stamps a line, or the desk's when the phone does not answer."""
	out = sh("date '+%m-%d %H:%M:%S'").strip()
	if not re.fullmatch(r"\d\d-\d\d \d\d:\d\d:\d\d", out):
		out = datetime.datetime.now().strftime("%m-%d %H:%M:%S")
	return out + ".000"


class GameLog:
	"""The game's own output copied into a file beside the CSV, a sample at a time: each copy asks
	logcat for the lines since the last it copied (-d -T), so the copy picks up where it left off
	after adb restarts (as a build is installed) or the phone is out of reach a while. A stream held
	open for the whole watch ended for good when adb restarted as a build went in, and the 4 December
	watch's copy stayed empty."""

	def __init__(self, path: str):
		self.path = path
		open(path, "a").close()   # beside the CSV even when the game says nothing
		self.since = phone_clock()
		self.edge = set()   # the lines copied at the last stamp, which the next copy hands back again

	def copy(self) -> bool:
		try:
			r = subprocess.run([ADB, "logcat", "-d", "-T", self.since] + LOG_TAGS, capture_output=True, timeout=60)
		except Exception:
			return False
		if r.returncode != 0:
			return False
		new = []
		for line in r.stdout.decode("utf-8", "replace").replace("\r", "").split("\n"):
			# Lines without a stamp are logcat's own ("--------- beginning of main").
			if STAMP.match(line) and line not in self.edge:
				new.append(line)
		if new:
			last = new[-1][:18]
			edge = {line for line in new if line.startswith(last)}
			self.edge = (self.edge | edge) if last == self.since else edge
			self.since = last
			with open(self.path, "a", encoding="utf-8") as f:
				f.write("\n".join(new) + "\n")
		return True


def line_of(row: dict) -> str:
	def g(k, fmt="%s"):
		v = row.get(k, "")
		return fmt % v if v != "" else "-"
	mem = "rss %s MB (anon %s)" % (g("total_rss_mb"), g("anon_rss_mb"))
	if row.get("total_pss_mb", "") != "":
		mem += ", native %s, egl %s, gl %s, gfx %s, pss %s" % (
			g("native_alloc_mb"), g("egl_mb"), g("gl_mb"), g("graphics_mb"), g("total_pss_mb"))
	return ("%s +%4ss %s %-5s | %s | %s fps (worst %s ms) | cpu %s%% | "
	        "skin %s gpu %s big %s | status %s%s | batt %s%% %s%s") % (
		row["time"], row["elapsed_s"], ("pid " + row["pid"]) if row.get("pid") else "no game", g("aa_mode"),
		mem, g("fps"), g("worst_frame_ms"), g("cpu_pct"),
		g("skin_c"), g("gpu_c"), g("big_c"), g("thermal_status"),
		(" throttle " + row["throttle"]) if row.get("throttle") else "",
		g("battery_pct"), "charging" if row.get("charging") == "yes" else "on battery",
		("  ** " + row["event"]) if row.get("event") else "")


def watch(args) -> None:
	os.makedirs(args.out, exist_ok=True)
	# The folder sits inside the Godot project, whose importer took each CSV for a translation (a
	# file a column) and put them in the exports: Godot passes over a folder with a .gdignore.
	open(os.path.join(args.out, ".gdignore"), "a").close()
	stamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
	path = os.path.join(args.out, stamp + ".csv")
	crashes = os.path.join(args.out, stamp + "_crash.txt")
	game_log = GameLog(os.path.join(args.out, stamp + "_godot.log"))
	print("watching %s every %ss for %s minutes into %s" % (PKG, args.every, args.minutes, path), flush=True)
	if args.meminfo:
		print("Android's full memory count is on (--meminfo): every read makes the game collect its garbage,"
		      " a pop in its music and a long frame", flush=True)
	if args.perf:
		sh("run-as %s touch files/perf_log" % PKG)
		print("the game's frame log is on (files/perf_log); it starts with the game, so launch it now", flush=True)
	start = time.monotonic()
	last_pid, layer = None, ""
	try:
		with open(path, "w", newline="") as f:
			w = csv.DictWriter(f, fieldnames=FIELDS, extrasaction="ignore")
			w.writeheader()
			f.flush()
			while time.monotonic() - start < args.minutes * 60:
				t0 = time.monotonic()
				row = {"time": datetime.datetime.now().strftime("%H:%M:%S"), "elapsed_s": int(t0 - start)}
				row.update(battery())
				if "battery_pct" not in row:
					# adb answers nothing (the cable out, the phone locked to adb): no read of the
					# game either way, so no word that it has gone.
					row["event"] = "the phone is out of reach"
				else:
					pid = pid_of()
					row["pid"] = pid
					if last_pid is not None and pid != last_pid:
						row["event"] = ("the game restarted (pid %s was %s)" % (pid, last_pid)) if pid and last_pid else (
							"the game is gone" if last_pid else "the game started")
						if last_pid:
							crash_tail(crashes)
						layer = ""
					last_pid = pid
					if pid:
						row.update(proc_memory(pid))
						if args.meminfo:
							row.update(meminfo())
						row["cpu_pct"] = cpu_pct(pid)
						layer = layer or layer_name()
						if layer:
							fr = frame_rate(layer)
							row.update(fr)
							if "fps" not in fr:
								layer = ""   # found again next sample (the view remade, or the game in the background)
					row.update(thermal())
					row.update(saved_settings())
				w.writerow(row)
				f.flush()
				print(line_of(row), flush=True)
				game_log.copy()
				time.sleep(max(0.0, args.every - (time.monotonic() - t0)))
	except KeyboardInterrupt:
		print("stopped", flush=True)
	finally:
		game_log.copy()
		if args.perf:
			sh("run-as %s rm -f files/perf_log" % PKG)
	print("done: python3 tools/phone_watch.py summary %s" % path, flush=True)


def num(v):
	try:
		return float(v)
	except (TypeError, ValueError):
		return None


def clock(rows) -> None:
	"""Each row's seconds on the wall clock ("t"), so the CSVs of a watch stopped and started
	again read as one run (a day's rollover counted)."""
	day = 0
	last = None
	for r in rows:
		h, m, s = (int(x) for x in r["time"].split(":"))
		t = h * 3600 + m * 60 + s
		if last is not None and t + day < last - 12 * 3600:
			day += 24 * 3600
		r["t"] = t + day
		last = r["t"]


def slope(points) -> float:
	"""Least squares, per minute, of (seconds, value) points."""
	if len(points) < 3:
		return 0.0
	xs = [p[0] / 60.0 for p in points]
	ys = [p[1] for p in points]
	mx, my = statistics.fmean(xs), statistics.fmean(ys)
	den = sum((x - mx) ** 2 for x in xs)
	return sum((x - mx) * (y - my) for x, y in zip(xs, ys)) / den if den else 0.0


PERF_NUMBERS = (("fps", r"([\d.]+) fps"), ("frame", r"frame ([\d.]+) ms"), ("process", r"process ([\d.]+),"),
                ("render", r"render ([\d.]+),"), ("rest", r"rest ([\d.]+)"), ("map draw", r"map draw ([\d.]+)"),
                ("map tick", r"map tick ([\d.]+)"), ("draw calls", r"draw calls (\d+)"), ("nodes", r"nodes (\d+)"),
                ("orphans", r"orphans (\d+)"))


def perf_lines(csv_path: str) -> list:
	"""The frame log's lines (PerfLog) in the godot log beside a watch's CSV, as (seconds on the
	clock, {number: value}, {group of views: milliseconds}, {what the screen showed: (frames,
	milliseconds a frame)})."""
	log = csv_path[:-4] + "_godot.log"
	out = []
	if not os.path.isfile(log):
		return out
	seen = set()
	with open(log, encoding="utf-8", errors="replace") as f:
		for line in f:
			if "perf: " not in line:
				continue
			if line.strip() in seen:
				continue   # a line a log holds twice, put together from captures that overlap
			seen.add(line.strip())
			when = re.search(r"(\d\d):(\d\d):(\d\d)\.\d+", line)
			if not when:
				continue
			body = line.split("perf: ", 1)[1]
			nums = {}
			for name, pat in PERF_NUMBERS:
				m = re.search(pat, body)
				if m:
					nums[name] = float(m.group(1))
			views = {}
			m = re.search(r"views: ([^;]*)", body)
			if m:
				for part in m.group(1).split(","):
					vm = re.match(r"\s*(.+?) ([\d.]+)$", part.strip())
					if vm:
						views[vm.group(1)] = float(vm.group(2))
			shown = {}
			m = re.search(r"shown: ([^;]*)", body)
			if m:
				for part in m.group(1).split(","):
					sm = re.match(r"\s*(.+?) ([\d.]+) ms \((\d+)\)$", part.strip())
					if sm:
						shown[sm.group(1)] = (int(sm.group(3)), float(sm.group(2)))
			h, mi, s = (int(x) for x in when.groups())
			out.append((h * 3600 + mi * 60 + s, nums, views, shown))
	return out


def perf_summary(lines: list) -> None:
	"""A stretch's frame log lines averaged, each line being five seconds of frames."""
	if not lines:
		return
	mean = lambda k: statistics.fmean([n[k] for _, n, _, _ in lines if k in n]) if any(k in n for _, n, _, _ in lines) else None
	parts = []
	for k, fmt in (("fps", "%.1f fps"), ("frame", "frame %.1f ms")):
		v = mean(k)
		if v is not None:
			parts.append(fmt % v)
	print("  frame log (%d lines)    %s" % (len(lines), ", ".join(parts)))
	# The frames by what the screen showed, over every line: what the A/B reads, needing no marks.
	shown = {}
	for _, _, _, by in lines:
		for state, (frames, ms) in by.items():
			f, total = shown.get(state, (0, 0.0))
			shown[state] = (f + frames, total + frames * ms)
	order = ["map", "map touched", "in hand", "fight", "other"]
	states = [st for st in order + sorted(set(shown) - set(order)) if st in shown and shown[st][0] > 0]
	if states:
		print("  by what was shown      %s" % ", ".join("%s %.1f ms, %.1f fps (%d frames)" % (
			st, shown[st][1] / shown[st][0], 1000.0 * shown[st][0] / shown[st][1], shown[st][0]) for st in states))
	split = ["%s %.1f" % (k, mean(k)) for k in ("process", "render", "rest", "map draw", "map tick") if mean(k) is not None]
	print("  a frame, ms            %s" % ", ".join(split))
	groups = sorted({g for _, _, v, _ in lines for g in v})
	if groups:
		print("  views rendered, ms     %s" % ", ".join("%s %.1f" % (g, statistics.fmean([v.get(g, 0.0) for _, _, v, _ in lines])) for g in groups))
	counts = ["%s %.0f" % (k, mean(k)) for k in ("draw calls", "nodes", "orphans") if mean(k) is not None]
	print("  counts                 %s" % ", ".join(counts))


def summary(args) -> None:
	rows = []
	perf = []
	for path in args.csv:
		perf += perf_lines(path)
		with open(path, newline="") as f:
			# A row that read nothing at all (no game, no heat, no battery) is a watch whose adb
			# was gone, as when the watch is stopped mid-sample: dropped with its event.
			part = [r for r in csv.DictReader(f) if r["pid"] or r["skin_c"] or r["battery_pct"]]
		clock(part)
		rows += part
	rows.sort(key=lambda r: r["t"])
	marks = []   # (seconds, label): when each part of the test began, as the tester called it
	for part in args.marks.split(","):
		if "=" in part:
			when, label = part.split("=", 1)
			h, m, s = ([int(x) for x in when.strip().split(":")] + [0, 0])[:3]
			marks.append((h * 3600 + m * 60 + s, label.strip()))
	marks.sort()

	def label_at(t: int) -> str:
		label = ""
		for when, name in marks:
			if t >= when:
				label = name
		return label

	for r in rows:
		if r.get("event"):
			print("%s: %s" % (r["time"], r["event"]))
	# A stretch: the game under one pid, one AA mode and one part of the test.
	stretches, cur, key = [], [], None
	for r in rows:
		k = (r["pid"], r["aa_mode"], label_at(r["t"])) if r["pid"] else None
		if k != key and cur:
			stretches.append(cur)
			cur = []
		key = k
		if k:
			cur.append(r)
	if cur:
		stretches.append(cur)
	for s in stretches:
		minutes = (s[-1]["t"] - s[0]["t"]) / 60.0
		label = label_at(s[0]["t"])
		print("\n%s%s to %s, %.1f minutes: pid %s, AA %s, %d samples" % (
			(label + ", ") if label else "", s[0]["time"], s[-1]["time"], minutes, s[0]["pid"], s[0]["aa_mode"], len(s)))
		for col, label in (("total_rss_mb", "in RAM (RSS)"), ("anon_rss_mb", "of it anonymous"), ("swap_mb", "swapped out"),
		                   ("native_alloc_mb", "native heap allocated"), ("egl_mb", "EGL mtrack"), ("gl_mb", "GL mtrack"),
		                   ("graphics_mb", "Graphics"), ("total_pss_mb", "total PSS")):
			# A CSV from before a column was read lacks it (the anonymous share before 4 December).
			pts = [(r["t"], num(r.get(col))) for r in s if num(r.get(col)) is not None]
			if pts:
				vals = [p[1] for p in pts]
				print("  %-22s %7.1f -> %7.1f MB (most %7.1f), %+6.1f MB a minute (the second half %+6.1f)" % (
					label, vals[0], vals[-1], max(vals), slope(pts), slope(pts[len(pts) // 2:])))
		fps = [num(r["fps"]) for r in s if num(r["fps"]) is not None]
		if fps:
			fps_sorted = sorted(fps)
			worst = [num(r["worst_frame_ms"]) for r in s if num(r["worst_frame_ms"]) is not None]
			hz = sorted({r["refresh_hz"] for r in s if r["refresh_hz"]})
			print("  frame rate             median %.1f, tenth percentile %.1f, least %.1f fps; longest frame %.0f ms; display %s Hz" % (
				statistics.median(fps), fps_sorted[len(fps_sorted) // 10], fps_sorted[0], max(worst) if worst else 0, "/".join(hz)))
		cpu = [num(r["cpu_pct"]) for r in s if num(r["cpu_pct"]) is not None]
		if cpu:
			print("  game CPU               median %.0f%%, most %.0f%% (100 is one core)" % (statistics.median(cpu), max(cpu)))
		for col, label in (("skin_c", "skin"), ("gpu_c", "GPU"), ("big_c", "big cores"), ("battery_c", "battery")):
			v = [num(r[col]) for r in s if num(r[col]) is not None]
			if v:
				print("  %-22s %.1f -> %.1f C (most %.1f)" % (label, v[0], v[-1], max(v)))
		perf_summary([p for p in perf if s[0]["t"] <= p[0] <= s[-1]["t"] + 10])
		status = [int(r["thermal_status"]) for r in s if r["thermal_status"].isdigit()]
		throttles = sorted({x.split("=")[0] for r in s for x in r["throttle"].split()})
		print("  thermal status most %s; throttles seen: %s; charging: %s" % (
			max(status) if status else "-", ", ".join(throttles) or "none",
			"/".join(sorted({r["charging"] for r in s if r["charging"]})) or "-"))
	print("\n(the 4.7 leak grew the native heap about %.0f MB a minute, read with --meminfo)" % LEAK_47)


def main() -> None:
	ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
	ap.add_argument("command", nargs="?", default="watch", choices=["watch", "summary"])
	ap.add_argument("csv", nargs="*", help="summary: the CSVs a watch wrote, read as one run")
	ap.add_argument("--marks", default="", help='summary: "09:26=battle,09:38=skirmish", when each part began')
	ap.add_argument("--every", type=float, default=10.0, help="seconds between samples")
	ap.add_argument("--minutes", type=float, default=60.0, help="how long to watch")
	ap.add_argument("--out", default="build/phone_watch", help="the folder for the CSV and the logs")
	ap.add_argument("--perf", action="store_true", help="the debug build's frame log on for the watch (PerfLog)")
	ap.add_argument("--meminfo", action="store_true",
	                help="Android's full memory count every sample (dumpsys meminfo), for a leak hunt: each read "
	                     "makes the game collect its garbage, a pop in its music and a long frame")
	args = ap.parse_args()
	if args.command == "summary":
		if not args.csv:
			sys.exit("summary needs the CSV")
		summary(args)
	else:
		watch(args)


if __name__ == "__main__":
	main()

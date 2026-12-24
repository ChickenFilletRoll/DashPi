#!/bin/bash -e

on_chroot << 'EOF'
# Install GTFS-Realtime protobuf & recurring events without touching Debian apt packages
pip3 install --break-system-packages --ignore-installed gtfs-realtime-bindings recurring-ical-events

# Create DashPi app directory
mkdir -p /opt/dashpi/templates

# Create default user config file
cat > /opt/dashpi/settings.json << 'EOL'
{
  "nta_api_key": "",
  "tfi_stops": "1358, 7612",
  "luas_stops": "STS, ABB",
  "ical_url": "",
  "flights": [
    {
      "flight_no": "EI 105",
      "route": "DUB -> JFK",
      "date": "2027-01-15 11:00",
      "gate": "T2 / Gate 404",
      "status": "Scheduled"
    }
  ]
}
EOL
chown -R pi:pi /opt/dashpi

# Create Flask backend (/opt/dashpi/app.py)
cat > /opt/dashpi/app.py << 'EOL'
import json, os, time, requests
import xml.etree.ElementTree as ET
from datetime import datetime, timezone
from flask import Flask, render_template, request, redirect, url_for, jsonify
from google.transit import gtfs_realtime_pb2
import icalendar, recurring_ical_events
from dateutil import tz

app = Flask(__name__)
SETTINGS_FILE = "/opt/dashpi/settings.json"
CACHE = {"tfi": [], "tfi_ts": 0}

def load_settings():
    with open(SETTINGS_FILE, "r") as f:
        return json.load(f)

def save_settings(data):
    with open(SETTINGS_FILE, "w") as f:
        json.dump(data, f, indent=2)

def get_luas(stop_codes):
    results = []
    for code in [c.strip().upper() for c in stop_codes.split(",") if c.strip()]:
        try:
            base = "https://rpa.ie"
            url = base + "/xml/get.ashx?action=forecast&stop=" + code + "&encrypt=false"
            r = requests.get(url, timeout=8)
            root = ET.fromstring(r.content)
            stop_name = root.attrib.get("stop", code)
            trams = []
            for direction in root.findall("direction"):
                dir_name = direction.attrib.get("name", "")
                for tram in direction.findall("tram"):
                    due = tram.attrib.get("dueMins", "")
                    dest = tram.attrib.get("destination", "")
                    if dest and "No trams" not in dest:
                        mins = "DUE" if due == "DUE" else f"{due} min"
                        trams.append({"dir": dir_name, "dest": dest, "due": mins})
            results.append({"stop": f"{stop_name} ({code})", "trams": trams[:6]})
        except Exception as e:
            results.append({"stop": code, "trams": [{"dir": "Error", "dest": str(e), "due": "--"}]})
    return results

def get_tfi(api_key, stop_ids):
    if not api_key or not stop_ids:
        return []
    now = time.time()
    if now - CACHE["tfi_ts"] < 65 and CACHE["tfi"]:
        return CACHE["tfi"]

    target_stops = {s.strip() for s in stop_ids.split(",") if s.strip()}
    arrivals = []
    try:
        headers = {"x-api-key": api_key}
        tfi_base = "https://nationaltransport.ie"
        r = requests.get(tfi_base + "/gtfsr/v2/TripUpdates", headers=headers, timeout=15)
        feed = gtfs_realtime_pb2.FeedMessage()
        feed.ParseFromString(r.content)
        current_ts = int(time.time())
        for entity in feed.entity:
            if entity.HasField("trip_update"):
                route_id = entity.trip_update.trip.route_id
                for stu in entity.trip_update.stop_time_update:
                    sid = stu.stop_id
                    short_sid = sid.split(":")[-1]
                    if sid in target_stops or short_sid in target_stops:
                        arr_ts = stu.arrival.time if stu.HasField("arrival") else stu.departure.time
                        if arr_ts > current_ts - 60:
                            mins = max(0, round((arr_ts - current_ts) / 60))
                            arrivals.append({
                                "stop": short_sid,
                                "route": route_id.split("-")[-1] if "-" in route_id else route_id,
                                "mins": "DUE" if mins == 0 else f"{mins} min",
                                "sort_ts": arr_ts
                            })
        arrivals.sort(key=lambda x: x["sort_ts"])
        CACHE["tfi"] = arrivals[:10]
        CACHE["tfi_ts"] = now
    except Exception as e:
        arrivals = [{"stop": "API", "route": "ERR", "mins": str(e)[:25]}]
    return CACHE["tfi"] or arrivals[:10]

def get_calendar(ical_url):
    if not ical_url:
        return []
    events_out = []
    try:
        r = requests.get(ical_url, timeout=10)
        cal = icalendar.Calendar.from_ical(r.content)
        local_tz = tz.gettz("Europe/Dublin")
        now = datetime.now(local_tz)
        end = now.replace(hour=23, minute=59, second=59)
        events = recurring_ical_events.of(cal).between(now, end)
        for ev in events:
            start = ev.get("DTSTART").dt
            if hasattr(start, "astimezone"):
                start_str = start.astimezone(local_tz).strftime("%H:%M")
            else:
                start_str = "All Day"
            events_out.append({"time": start_str, "title": str(ev.get("SUMMARY", "Event"))})
        events_out.sort(key=lambda x: x["time"])
    except Exception as e:
        events_out = [{"time": "ERR", "title": str(e)[:40]}]
    return events_out[:8]

@app.route("/")
def index():
    return render_template("index.html")

@app.route("/api/data")
def api_data():
    cfg = load_settings()
    local_tz = tz.gettz("Europe/Dublin")
    now = datetime.now(local_tz)
    return jsonify({
        "time": now.strftime("%H:%M"),
        "date": now.strftime("%A, %d %B %Y"),
        "luas": get_luas(cfg.get("luas_stops", "")),
        "tfi": get_tfi(cfg.get("nta_api_key", ""), cfg.get("tfi_stops", "")),
        "calendar": get_calendar(cfg.get("ical_url", "")),
        "flights": cfg.get("flights", [])
    })

@app.route("/settings", methods=["GET", "POST"])
def settings():
    cfg = load_settings()
    if request.method == "POST":
        cfg["nta_api_key"] = request.form.get("nta_api_key", "").strip()
        cfg["tfi_stops"] = request.form.get("tfi_stops", "").strip()
        cfg["luas_stops"] = request.form.get("luas_stops", "").strip()
        cfg["ical_url"] = request.form.get("ical_url", "").strip()
        flights = []
        fn = request.form.getlist("flight_no")
        rt = request.form.getlist("route")
        dt = request.form.getlist("date")
        gt = request.form.getlist("gate")
        st = request.form.getlist("status")
        for i in range(len(fn)):
            if fn[i].strip():
                flights.append({
                    "flight_no": fn[i].strip(),
                    "route": rt[i].strip(),
                    "date": dt[i].strip(),
                    "gate": gt[i].strip(),
                    "status": st[i].strip()
                })
        cfg["flights"] = flights
        save_settings(cfg)
        CACHE["tfi_ts"] = 0
        return redirect(url_for("index"))
    return render_template("settings.html", cfg=cfg)

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
EOL

# Create Kiosk Dashboard UI (/opt/dashpi/templates/index.html)
cat > /opt/dashpi/templates/index.html << 'EOL'
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <title>DashPi — Day at a Glance</title>
  <style>
    * { box-sizing: border-box; margin: 0; padding: 0; font-family: system-ui, -apple-system, sans-serif; }
    body { background: #0b0f19; color: #f1f5f9; height: 100vh; padding: 24px; display: grid; grid-template-columns: 1fr 1.2fr; gap: 20px; overflow: hidden; }
    .col { display: flex; flex-direction: column; gap: 20px; }
    .card { background: #151c2c; border: 1px solid #263147; border-radius: 16px; padding: 20px; flex: 1; overflow: hidden; }
    .header-card { flex: 0 0 auto; background: linear-gradient(135deg, #1e293b, #0f172a); }
    #clock { font-size: 4.5rem; font-weight: 800; letter-spacing: -2px; color: #38bdf8; line-height: 1; }
    #date { font-size: 1.3rem; color: #94a3b8; margin-top: 6px; }
    h2 { font-size: 1.1rem; text-transform: uppercase; letter-spacing: 1px; color: #94a3b8; margin-bottom: 14px; border-bottom: 1px solid #263147; padding-bottom: 8px; }
    .row { display: flex; justify-content: space-between; align-items: center; padding: 10px 0; border-bottom: 1px solid #1e293b; font-size: 1.15rem; }
    .row:last-child { border-bottom: none; }
    .badge { background: #0284c7; color: white; font-weight: 700; padding: 4px 10px; border-radius: 8px; font-size: 0.95rem; }
    .luas-badge { background: #16a34a; }
    .due { color: #4ade80; font-weight: 700; }
    .flight-box { background: #1e293b; border-radius: 12px; padding: 14px; margin-bottom: 12px; }
    .flight-top { display: flex; justify-content: space-between; font-size: 1.3rem; font-weight: 700; color: #f8fafc; }
    .flight-sub { display: flex; justify-content: space-between; color: #94a3b8; margin-top: 6px; font-size: 1rem; }
    .hint { position: fixed; bottom: 8px; right: 16px; font-size: 0.8rem; color: #475569; }
  </style>
</head>
<body>
  <div class="col">
    <div class="card header-card">
      <div id="clock">--:--</div>
      <div id="date">Loading...</div>
    </div>
    <div class="card">
      <h2>📅 Today's Calendar</h2>
      <div id="calendar-list">Loading events...</div>
    </div>
  </div>
  <div class="col">
    <div class="card" style="flex: 0 0 auto;">
      <h2>✈️ Upcoming Flights</h2>
      <div id="flights-list">No flights configured</div>
    </div>
    <div class="card">
      <h2>🚆 Live TFI & Luas Departures</h2>
      <div id="transport-list">Loading live departures...</div>
    </div>
  </div>
  <div class="hint">Configure at http://dashpi.local</div>

  <script>
    async function refresh() {
      try {
        const res = await fetch('/api/data');
        const data = await res.json();
        document.getElementById('clock').innerText = data.time;
        document.getElementById('date').innerText = data.date;

        const calEl = document.getElementById('calendar-list');
        calEl.innerHTML = data.calendar.length
          ? data.calendar.map(e => `<div class="row"><span>${e.title}</span><span class="badge">${e.time}</span></div>`).join('')
          : '<div class="row" style="color:#64748b">No events remaining today</div>';

        const flEl = document.getElementById('flights-list');
        flEl.innerHTML = data.flights.length
          ? data.flights.map(f => `
              <div class="flight-box">
                <div class="flight-top"><span>${f.flight_no} • ${f.route}</span><span style="color:#38bdf8">${f.status}</span></div>
                <div class="flight-sub"><span>🕒 ${f.date}</span><span>🚪 ${f.gate}</span></div>
              </div>`).join('')
          : '<div style="color:#64748b">No flights added</div>';

        let trHtml = '';
        data.luas.forEach(stop => {
          stop.trams.forEach(t => {
            trHtml += `<div class="row"><span><span class="badge luas-badge">LUAS</span> ${t.dest} <small style="color:#64748b">(${stop.stop})</small></span><span class="due">${t.due}</span></div>`;
          });
        });
        data.tfi.forEach(b => {
          trHtml += `<div class="row"><span><span class="badge">${b.route}</span> Stop ${b.stop}</span><span class="due">${b.mins}</span></div>`;
        });
        document.getElementById('transport-list').innerHTML = trHtml || '<div style="color:#64748b">No departures right now</div>';
      } catch (e) { console.error(e); }
    }
    refresh();
    setInterval(refresh, 30000);
  </script>
</body>
</html>
EOL

# Create Web Settings Control Panel (/opt/dashpi/templates/settings.html)
cat > /opt/dashpi/templates/settings.html << 'EOL'
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>DashPi Settings</title>
  <style>
    body { background: #0f172a; color: #f8fafc; font-family: system-ui, sans-serif; max-width: 650px; margin: 30px auto; padding: 0 16px; }
    h1 { color: #38bdf8; }
    label { display: block; margin-top: 16px; font-weight: 600; color: #cbd5e1; }
    input { width: 100%; padding: 10px; margin-top: 6px; border-radius: 8px; border: 1px solid #334155; background: #1e293b; color: white; font-size: 1rem; }
    .flight-card { background: #1e293b; padding: 14px; border-radius: 10px; margin-top: 12px; border: 1px solid #334155; }
    button { margin-top: 24px; padding: 14px 24px; background: #0284c7; color: white; border: none; border-radius: 8px; font-size: 1.1rem; font-weight: 700; cursor: pointer; width: 100%; }
  </style>
</head>
<body>
  <h1>⚙️ DashPi Control Panel</h1>
  <form method="POST">
    <label>NTA / TFI Primary API Key</label>
    <input name="nta_api_key" value="{{ cfg.nta_api_key }}" placeholder="Paste your NTA x-api-key here">

    <label>TFI Bus / Rail Stop Numbers (comma-separated)</label>
    <input name="tfi_stops" value="{{ cfg.tfi_stops }}" placeholder="e.g. 1358, 7612">

    <label>Luas 3-Letter Stop Codes (comma-separated)</label>
    <input name="luas_stops" value="{{ cfg.luas_stops }}" placeholder="e.g. STS, ABB, HEU, TAL">

    <label>Calendar Secret iCal (.ics) URL</label>
    <input name="ical_url" value="{{ cfg.ical_url }}" placeholder="https://google.com">

    <h2 style="margin-top:28px;">✈️ Flights (Leave Flight No blank to remove)</h2>
    {% for f in cfg.flights + [{"flight_no":"","route":"","date":"","gate":"","status":"Scheduled"}] %}
    <div class="flight-card">
      <input name="flight_no" value="{{ f.flight_no }}" placeholder="Flight No (e.g. EI 105)">
      <input name="route" value="{{ f.route }}" placeholder="Route (e.g. DUB -> LHR)">
      <input name="date" value="{{ f.date }}" placeholder="Date & Time (e.g. 2027-01-15 11:00)">
      <input name="gate" value="{{ f.gate }}" placeholder="Terminal / Gate">
      <input name="status" value="{{ f.status }}" placeholder="Status (e.g. On Time / Delayed)">
    </div>
    {% endfor %}

    <button type="submit">💾 Save & Update Dashboard</button>
  </form>
</body>
</html>
EOL

# Create systemd service for DashPi backend
cat > /etc/systemd/system/dashpi.service << 'EOL'
[Unit]
Description=DashPi Web Server
After=network.target

[Service]
User=pi
WorkingDirectory=/opt/dashpi
ExecStart=/usr/bin/python3 /opt/dashpi/app.py
Restart=always

[Install]
WantedBy=multi-user.target
EOL
systemctl enable dashpi.service

# Enable autologin on tty1 for pi
mkdir -p /etc/systemd/system/getty@tty1.service.d
cat > /etc/systemd/system/getty@tty1.service.d/autologin.conf << 'EOL'
[Service]
ExecStart=
ExecStart=-/sbin/agetty --autologin pi --noclear %I $TERM
EOL

# Create X11 kiosk launcher
cat > /home/pi/start-kiosk.sh << 'EOL'
#!/bin/bash
xset -dpms
xset s off
xset s noblank
unclutter -idle 0.5 -root &
openbox-session &
sleep 5
chromium --kiosk --noerrdialogs --disable-infobars --no-first-run --ozone-platform=x11 http://localhost:5000
EOL
chmod +x /home/pi/start-kiosk.sh
chown pi:pi /home/pi/start-kiosk.sh

cat >> /home/pi/.bash_profile << 'EOL'
if [ -z "$DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ]; then
    startx /home/pi/start-kiosk.sh -- -nocursor
fi
EOL
chown pi:pi /home/pi/.bash_profile
EOF

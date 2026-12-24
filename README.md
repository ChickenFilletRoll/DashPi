# DashPi 🖥️
[![Build DashPi](https://github.com/ChickenFilletRoll/DashPi/actions/workflows/build-distro.yml/badge.svg)](https://github.com/ChickenFilletRoll/DashPi/actions/workflows/build-distro.yml)
![GitHub Downloads (all assets, all releases)](https://img.shields.io/github/downloads/ChickenFilletRoll/DashPi/total)
![GitHub Release](https://img.shields.io/github/v/release/ChickenFilletRoll/DashPi)
![GitHub Issues](https://img.shields.io/github/issues/ChickenFilletRoll/DashPi)
![Static Badge](https://img.shields.io/badge/Hardware-Rpi_3-%2303b1fc?labelColor=%2303fc6b)

**DashPi** is a lightweight, custom 64-bit Linux dashboard OS built on top of **BasePi** (Debian 13 Trixie ARM64) for the **Raspberry Pi 3**. Designed as a clean "Day at a Glance" smart display, it skips heavy desktop bloat and boots straight into a full-screen, dark-mode kiosk showing your daily calendar, upcoming flights, and live Irish public transport departures.

---

## ✨ Features
* **Live TFI & Luas Departures:** Real-time bus and rail arrivals via the NTA GTFS-Realtime v2 API paired with instant Luas Inbound/Outbound tram forecasts.
* **Daily Calendar Agenda:** Syncs automatically with Google, Apple, or Outlook calendars using a private iCal (`.ics`) link.
* **Custom Flight Board:** Displays your tracked flights, routes, departure times, gates, and live status.
* **Phone & Chromebook Control Panel:** Configure your API keys, stop IDs, calendar link, and flights from any browser on your local network at `http://dashpi.local`—no SSH required.
* **Raspberry Pi 3 Optimized:** Runs bare-metal X11, Openbox, and Chromium Kiosk mode on top of BasePi's minimal footprint so it stays fast within 1GB of RAM.

---

## 🛠️ System Specs & Defaults
* **Base OS:** BasePi (Debian 13 Trixie ARM64)
* **Target Hardware:** Raspberry Pi 3 (Model B / B+ / A+)
* **Hostname:** `dashpi`
* **Default Username:** `pi`
* **Default Password:** `raspberry` *(Change this immediately after first boot)*
* **Dashboard UI:** `http://dashpi.local:5000`
* **Settings Control Panel:** `http://dashpi.local`

---

## 💾 Download & Flash

1. Download **`DashPi-Chromebook.zip`** from the **Releases** page (or from the **Artifacts** section of your latest GitHub Actions build).
2. Extract the archive to get the **`DashPi.bin`** disk image.

### On ChromeOS (No Linux Required)
1. Install and open the **Chromebook Recovery Utility** from the Chrome Web Store.
2. Click the **Gear icon** (top-right) and select **Use local image**.
3. Select `DashPi.bin`, choose your microSD card from the dropdown, and click **Create now**.

### On Windows, macOS, or Linux
1. Rename `DashPi.bin` to `DashPi.img` (if required by your flashing software).
2. Flash to your microSD card using **Raspberry Pi Imager**, **balenaEtcher**, or `dd`.

---

## ⚙️ Initial Setup & Configuration

1. **Boot Your Pi 3:** Insert the flashed microSD card into your Raspberry Pi 3, connect an HDMI screen and network cable (or Wi-Fi), and power it on. DashPi will automatically boot straight into the full-screen dashboard.
2. **Open the Control Panel:** On your phone, laptop, or Chromebook (connected to the same router), open a browser and go to:
   `http://dashpi.local`
3. **Enter Your Details:**
   * **NTA / TFI Primary API Key:** Paste your free `x-api-key` from the [NTA API Developer Portal](https://nationaltransport.ie).
   * **TFI Bus / Rail Stop Numbers:** Enter comma-separated stop IDs (e.g., `1358, 7612`).
   * **Luas 3-Letter Stop Codes:** Enter comma-separated stop codes (e.g., `STS, ABB, HEU, TAL`).
   * **Calendar Secret iCal (`.ics`) URL:** Paste your secret iCal feed link from Google Calendar, iCloud, or Outlook.
   * **Flights:** Add your flight numbers, routes, departure times, and gates.
4. Click **Save & Update Dashboard**—your screen will refresh automatically with your live data.

---

## 🔑 Security Note
SSH is enabled out of the box (`ssh pi@dashpi.local`). Be sure to change the default password after your first boot by logging in and running:
```bash
passwd
```

---

## 📄 License
Open-source and free to fork, modify, and build upon. Powered by **BasePi** and Raspberry Pi [pi-gen](https://github.com).

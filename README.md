# BasePi 🥧
[![Build BasePi](https://github.com/ChickenFilletRoll/BasePi/actions/workflows/build-distro.yml/badge.svg)](https://github.com/ChickenFilletRoll/BasePi/actions/workflows/build-distro.yml)
![GitHub Downloads](https://img.shields.io/github/downloads/ChickenFilletRoll/BasePi/total)
![GitHub Release](https://img.shields.io/github/v/release/ChickenFilletRoll/BasePi)
![GitHub Issues](https://img.shields.io/github/issues/ChickenFilletRoll/BasePi)
![Static Badge](https://img.shields.io/badge/Hardware-Rpi_3-%2303b1fc?labelColor=%2303fc6b)

**BasePi** is a minimal, bare-bones custom Linux distribution built specifically for the Raspberry Pi 3 [0.1.4]. Designed as a clean, lightweight foundation, it strips away unnecessary bloat so you can rapidly prototype, fork, and build your own specialized Raspberry Pi operating systems on top of it [0.1.4].

---

## ✨ Features
* **Ultra-Minimal Footprint:** Includes only essential base system stages (`stage0`–`stage2`)—no desktop bloatware, no pre-installed games, and no unnecessary background services [0.1.4].
* **Headless Ready:** SSH is enabled out of the box (`basepi.local`) for instant remote access [0.1.4].
* **Ready-to-Flash Image:** Pre-compiled and ready to download directly from the [Releases page](https://github.com/ChickenFilletRoll/BasePi/releases "RELEASES")[0.1.4].
* **Modular Architecture:** Easily extendable via custom `pi-gen` stages to add packages, dotfiles, and startup scripts.

---

## 🛠️ Default System Specs
* **Base OS:** Debian 13 (Trixie) ARM64 [0.1.4]
* **Target Hardware:** Raspberry Pi 3 [0.1.4]
* **Default Hostname:** `basepi` [0.1.4]
* **Default Username:** `pi` [0.1.4]
* **Default Password:** `raspberry` *(Change this immediately after first boot)* [0.1.4]
* **SSH:** Enabled by default [0.1.4]

---

## 💾 Download & Flash

1. Head over to the [BasePi Releases page](https://github.com/ChickenFilletRoll/BasePi/releases "RELEASES") and download **`BasePi-Chromebook.zip`** [0.1.4].
2. Extract the archive to get the **`BasePi.bin`** disk image [0.1.4].

### On ChromeOS (No Linux Required)
1. Open the **Chromebook Recovery Utility** [0.1.4].
2. Click the **Gear icon** (top-right) and select **Use local image** [0.1.4].
3. Select your `BasePi.bin` file, choose your microSD card, and click **Create now** [0.1.4].

### On Windows / macOS / Linux
1. Rename `BasePi.bin` to `BasePi.img` (if required by your flashing tool) [0.1.4].
2. Flash to your microSD card using **Raspberry Pi Imager**, **balenaEtcher**, or `dd` [0.1.4].

---

## 🧩 Extending BasePi (How to Build Off It)

Want to fork this repository and turn BasePi into your own custom distro?
* **Add Packages:** Edit `custom-stage/00-install-apps/00-packages` and list any `apt` packages separated by spaces.
* **Run Custom Setup Scripts:** Add shell commands inside `custom-stage/00-install-apps/01-run.sh` using `on_chroot` to configure users, services, or system files before the image is packaged.
* **Modify System Settings:** Update variables like `TARGET_HOSTNAME`, `TIMEZONE_DEFAULT`, or `STAGE_LIST` inside the root `config` file.

---
## Further Info

For further info about BasePi, check out our [wiki](https://github.com/ChickenFilletRoll/BasePi/wiki "BasePi Wiki")

---
## 📄 License
This project is open-source and free to fork, modify, and distribute. Built using the official Raspberry Pi [pi-gen](https://github.com "Raspberry Pi pi-gen repository") build tool.

# Ringer Studio feat. Aaditya, Siddharth and Ruke (v5.2 PRO)

**Ringer Studio** is an all-in-one, bloat-free standalone Windows desktop application (Dark Mode UI) for PC Gaming Audit, Optimization, and Diagnostics. Built for maximum FPS, low input latency, and long-term system stability, it supports **Windows 7 SP1 through Windows 11** with an automatic OS-Guard engine—requiring no installation or external files.

## Key Features

* **100% Read-Only Deep System Audit (Manual Control):** Run a 9-stage hardware, BIOS, driver, storage, crash log, network, and gaming configuration scan on demand with **Start**, **Stop**, and **Restart** controls, plus one-click Dark-Mode HTML report export.
* **Multi-Windows OS-Guard:** Automatically detects your exact Windows version, build number, and architecture (`x64`/`x86`) to block incompatible tweaks or runtimes on older OS versions.
* **Zero-Bloat Core Gaming Runtimes:** Verifies and installs only the 5 essential Microsoft gaming runtimes (`Visual C++ x64/x86`, `DirectX Legacy DLLs`, `.NET 8+ Desktop Runtime`, and `Edge WebView2`) using exact registry and DLL verification to prevent false warnings on rescans.
* **16 Proven Gaming & OS Tweaks:** Covers Ultimate Performance Power Plan, Raw Mouse Input, Game Mode, HAGS, MPO (`OverlayTestMode=5`), Windowed Games Optimization, Game DVR, PCIe ASPM, USB Selective Suspend, CPU Max State, Native TSC Timer (HPET), Network Throttling, MMCSS High Priority, Fast Startup, Hibernation, and Cross-Device Resume policy.
* **Official WHQL Driver Center:** Scans Device Manager for missing or errored devices, extracts exact PCI/USB Hardware IDs (`VEN_xxxx&DEV_xxxx`), installs digitally signed drivers via Microsoft's Windows Update API, and provides direct Microsoft Update Catalog and official vendor links.
* **Basic & Pro Engineer Tools:** One-click Flush DNS, Full Network Stack Reset (`Winsock + TCP/IP + DHCP`), Live Graphics Driver Reset (`Win + Ctrl + Shift + B`), Temp/DirectX/NVIDIA Shader Cache Cleaner, Explorer Restart, DISM/SFC checks, Top 10 RAM Inspector, and clean PC Restart.
* **Mandatory Safety & Permanent Rollback:** Requires a Windows System Restore Point before any modification, enforces explicit **Yes/No** permission dialogs for every action, and stores exact pre-tool values in a dual-saved vault so any change can be reverted—even months later.

## How Ringer Studio Works

1. **Instant Launch & OS-Guard Check**
   Opens directly into a dark-mode 7-tab desktop dashboard and automatically detects your Windows version (`Win7`–`Win11`), build number, and system architecture so only compatible tweaks and runtimes are enabled.

2. **Manual Startup & Persistent State Tracking**
   No scan runs automatically on startup. The app loads your saved local vault so previously applied tweaks and installed runtimes stay accurately tracked across restarts and shutdowns.

3. **9-Stage Manual Deep System Audit**
   Clicking **Start Scan** executes a 100% read-only audit across 9 stages:
   * **Stage 1:** OS profile and compatibility guard status
   * **Stage 2:** CPU, motherboard/BIOS, RAM channel/XMP speed, 64-bit GPU VRAM, driver age, Secure Boot, TPM 2.0, and VBS/HVCI
   * **Stage 3:** Device Manager deep scan for missing or errored PnP drivers
   * **Stage 4:** Audit of all 16 gaming, power, and latency settings
   * **Stage 5:** Active monitor resolution and refresh rate vs. maximum supported Hz
   * **Stage 6:** SSD/NVMe SMART health, temperatures, wear, free space, and 7-day Event Viewer crash logs (`stornvme`, `WHEA-Logger`, `nvlddmkm`/`amdkmdag`, `Kernel-Power 41`)
   * **Stage 7:** Ethernet/Wi-Fi link speed and live ping, jitter, and packet loss
   * **Stage 8:** Running processes, idle RAM usage, top memory consumers, background bloat, startup items, and pending reboots
   * **Stage 9:** Exact registry and DLL verification of the 5 core Microsoft gaming runtimes

   You can pause/stop or restart the scan anytime, and export the full Dark-Mode HTML report directly to your Desktop.

4. **Mandatory Step 0 System Restore Point Gate**
   Before any modifying action (applying/reverting a tweak, installing/uninstalling a runtime, installing drivers, running maintenance resets, or Reset All), the app requires creating a Windows System Restore Point. Selecting **NO** blocks the edit completely.

5. **Permanent Dual-Vault Backup & Full Rollback**
   Every pre-tool value (registry keys, original Power Plan GUID, BCD timer, and hibernation state) is automatically saved in two redundant vaults along with raw `.reg` snapshots:
   * **Primary Vault:** `C:\ProgramData\Ringer_Studio\vault_v5.json`
   * **Mirror Vault:** `%LOCALAPPDATA%\Ringer_Studio\vault_v5_mirror.json`
   * **Registry Snapshots:** `C:\ProgramData\Ringer_Studio\reg_backups\`

   You can individually undo any tweak or use **Reset All to Default Values** anytime—even months later.

## Requirements

* **OS:** Windows 7 SP1, Windows 8 / 8.1, Windows 10, or Windows 11 (`x64` / `x86`)
* **Privileges:** Administrator rights (automatically requested on launch)

## How to Run

1. Download **`Ringer_Studio.exe`**.
2. Double-click **`Ringer_Studio.exe`** to run directly—no installation or extra files required.
3. Click **Yes** when the Administrator (UAC) prompt appears.

## Credits

Developed by **Ringer Studio** — *feat. Aaditya, Siddharth, and Ruke*.

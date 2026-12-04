# ASARPCBoost — Ringer Studio feat. Aaditya, Siddharth and Ruke (v6.0 PRO)

**ASARPCBoost** is a 100% pure native C# (`.NET WPF`), zero-PowerShell, bloat-free Windows desktop suite for PC Gaming Audits, Optimization, Core Runtime Verification, and Diagnostics. Built for maximum FPS, low input latency, and full reversibility, it supports Windows 7 SP1 through Windows 11 with a single standalone executable and an automatic OS-Guard engine.

## What's New in v6.0 PRO
* **100% Pure Native C# (Zero PowerShell):** Rebuilt completely in native C# using Windows Registry, WMI, EventLogReader, NetworkInformation, and Win32 APIs—eliminating PowerShell-inside-EXE antivirus false positives and delivering faster startup and scans.
* **100% Clean English Interface:** Every dashboard tab, tooltip, Yes/No confirmation modal, audit note, activity log, and HTML report is written in clear English.

## Key Features
* **100% Read-Only 9-Stage Deep System Audit (Manual Control):** On-demand hardware, BIOS, RAM XMP, 64-bit GPU VRAM, Secure Boot/TPM 2.0/HVCI, Device Manager drivers, 16 tweaks, monitor refresh rate, SSD/NVMe SMART health, 7-day Event Viewer crash logs (`stornvme`, `WHEA-Logger`, `nvlddmkm`/`amdkmdag`, `Kernel-Power 41`), Ethernet/Wi-Fi link speed, live ping/jitter, background bloat, and core runtimes audit—with Start, Stop, Restart controls and Dark-Mode HTML report export.
* **Multi-Windows OS-Guard:** Automatically detects Windows 7 SP1, 8, 8.1, 10, and 11, build number, and architecture (`x64`/`x86`) to block incompatible tweaks or runtimes.
* **Zero-Bloat Core Gaming Runtimes:** Verifies and installs only the 5 essential Microsoft gaming runtimes (`Visual C++ x64/x86`, `DirectX Legacy DLLs`, `.NET 8+ Desktop Runtime`, and `Edge WebView2`) using exact Registry and DLL checks.
* **16 Reversible Gaming & OS Tweaks:** Ultimate Performance Power Plan, Raw Mouse Input, Game Mode, HAGS, MPO (`OverlayTestMode=5`), Windowed Games Optimization, Game DVR Off, PCIe ASPM Off, USB Selective Suspend Off, CPU Max State 100%, Native TSC Timer, Network Throttling Index, MMCSS High Priority, Fast Startup Off, Hibernation Off, and Cross-Device Resume Off.
* **Official WHQL Driver Center:** Detects devices with Device Manager errors, extracts exact Hardware IDs, installs Microsoft digitally signed drivers via Windows Update COM API, and provides Microsoft Update Catalog and official vendor links.
* **Basic & Pro Engineer Tools:** One-click DNS flush, full Network Stack reset, live Graphics Driver restart (`Win + Ctrl + Shift + B`), Temp/DirectX/NVIDIA Shader cache cleaner, Explorer restart, DISM/SFC checks, Top 10 RAM inspector, and confirmed PC restart.
* **Mandatory Safety & Permanent Dual-Backup Vault:** Requires a Windows System Restore Point before any modifying action, prompts explicit Yes/No confirmation for every action, and saves pre-tool states in a dual-saved JSON vault (`%ProgramData%\ASARPCBoost` + `%LOCALAPPDATA%\ASARPCBoost`) plus `.reg` snapshots for 1-click individual revert or full Reset All.

## How to Run
1. Download **`ASARPCBoost.exe`** from the **Releases** section.
2. Double-click **`ASARPCBoost.exe`** and click **Yes** on the Administrator UAC prompt.
3. Click **Start Scan** to run the 9-stage read-only audit, then apply any tweaks, drivers, or tools you want.

## How to Build from Source (Windows)
Run **`Build_ASARPCBoost.bat`** — it compiles `ASARPCBoost.cs`, `MainWindow.xaml`, `ModalDialog.xaml`, `app.manifest`, and `ASAR.ico` directly into a single standalone `ASARPCBoost.exe` using Windows' built-in `.NET Framework 4.0` C# compiler (`csc.exe`) with zero third-party SDKs required.

using System;
using System.Collections;
using System.Collections.Generic;
using System.Diagnostics;
using System.Diagnostics.Eventing.Reader;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Management;
using System.Net.NetworkInformation;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Security.Principal;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Web.Script.Serialization;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Markup;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Threading;
using System.Xml;
using Microsoft.Win32;

[assembly: AssemblyTitle("ASARPCBoost - Ringer Studio feat. Aaditya, Siddharth and Ruke")]
[assembly: AssemblyDescription("100% Pure Native C# Standalone PC Gaming Audit, Core Runtimes, Tweaks & Full Rollback Suite")]
[assembly: AssemblyCompany("ASAR - Ringer Studio")]
[assembly: AssemblyProduct("ASARPCBoost (Ringer Studio v6.0 PRO)")]
[assembly: AssemblyVersion("6.0.0.0")]
[assembly: AssemblyFileVersion("6.0.0.0")]

namespace ASARPCBoost
{
    public static class WinGpuReset
    {
        [DllImport("user32.dll")]
        private static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, UIntPtr dwExtraInfo);

        private const uint KEYEVENTF_KEYUP = 0x0002;
        private const byte VK_LWIN = 0x5B;
        private const byte VK_CONTROL = 0x11;
        private const byte VK_SHIFT = 0x10;
        private const byte VK_B = 0x42;

        public static void TriggerDriverRestart()
        {
            keybd_event(VK_LWIN, 0, 0, UIntPtr.Zero);
            keybd_event(VK_CONTROL, 0, 0, UIntPtr.Zero);
            keybd_event(VK_SHIFT, 0, 0, UIntPtr.Zero);
            keybd_event(VK_B, 0, 0, UIntPtr.Zero);
            Thread.Sleep(60);
            keybd_event(VK_B, 0, KEYEVENTF_KEYUP, UIntPtr.Zero);
            keybd_event(VK_SHIFT, 0, KEYEVENTF_KEYUP, UIntPtr.Zero);
            keybd_event(VK_CONTROL, 0, KEYEVENTF_KEYUP, UIntPtr.Zero);
            keybd_event(VK_LWIN, 0, KEYEVENTF_KEYUP, UIntPtr.Zero);
        }
    }

    public class OSProfile
    {
        public string Caption;
        public string Version;
        public int Build;
        public string Arch;
        public string Family;
        public bool HasWinget;
        public bool IsAdmin;
        public ulong TotalMemKB;
        public ulong FreeMemKB;
    }

    public class AuditItem
    {
        public string Category;
        public string Check;
        public string Value;
        public string Status;
        public string Advice;
    }

    public class ProblemDriver
    {
        public string Name;
        public int ErrorCode;
        public string ErrorText;
        public string PNPId;
        public string HardwareId;
        public string Vendor;
        public string VendorUrl;
        public string CatalogUrl;
    }

    public class RegKeySpec
    {
        public string Name;
        public string Value;
        public string RegType;
    }

    public class ExtraRegSpec
    {
        public string Hive;
        public string SubKey;
        public string Name;
        public string Value;
        public string RegType;
    }

    public class TweakDef
    {
        public string Id;
        public string Name;
        public string Category;
        public string[] SupportedOS;
        public int MinBuild;
        public string Type;
        public string RegHive;
        public string RegSubKey;
        public string RegName;
        public string RegType;
        public string TargetValue;
        public bool IsHexMaxDword;
        public RegKeySpec[] Keys;
        public ExtraRegSpec ExtraReg;
        public string SubGroup;
        public string Setting;
        public int PowerTarget;
        public string Desc;
    }

    public class SoftwareDef
    {
        public string Id;
        public string Name;
        public string Category;
        public string[] SupportedOS;
        public string WingetId;
        public string UrlWin1011;
        public string UrlLegacy;
        public string Detector;
        public string Desc;
    }

    public class MaintToolDef
    {
        public string Id;
        public string BtnStyle;
        public string BtnTxt;
        public string Name;
        public string Desc;
        public string Action;
    }

    public class RegKeyBackup
    {
        public string Hive { get; set; }
        public string SubKey { get; set; }
        public string Name { get; set; }
        public bool Existed { get; set; }
        public string Value { get; set; }
        public string RegType { get; set; }
    }

    public class TweakBackup
    {
        public bool Applied { get; set; }
        public string AppliedAt { get; set; }
        public bool ExistedOriginally { get; set; }
        public string OriginalValue { get; set; }
        public string OriginalType { get; set; }
        public string ExtraNote { get; set; }
        public List<RegKeyBackup> ExtraBackup { get; set; }

        public TweakBackup()
        {
            ExtraBackup = new List<RegKeyBackup>();
        }
    }

    public class AppBackup
    {
        public bool InstalledByTool { get; set; }
        public string InstalledAt { get; set; }
        public string Method { get; set; }
        public string WingetId { get; set; }
    }

    public class VaultState
    {
        public string Version { get; set; }
        public string OSProfile { get; set; }
        public bool RestorePointCreated { get; set; }
        public string RestorePointDate { get; set; }
        public Dictionary<string, TweakBackup> Tweaks { get; set; }
        public Dictionary<string, AppBackup> Apps { get; set; }

        public VaultState()
        {
            Tweaks = new Dictionary<string, TweakBackup>();
            Apps = new Dictionary<string, AppBackup>();
        }
    }

    public class ScanCancelledException : Exception { }

    public class Program
    {
        private const string AppVersion = "6.0";
        private const string AppBrand = "ASARPCBoost - Ringer Studio feat. Aaditya, Siddharth and Ruke";

        private static bool DummyMode = false;
        private static string DataDir;
        private static string MirrorDir;
        private static string RegBackupDir;
        private static string StateFile;
        private static string MirrorFile;
        private static string LastReportPath = "";

        private static OSProfile OSInfo;
        private static VaultState State;

        private static Window MainWindow;
        private static Dictionary<string, FrameworkElement> UI = new Dictionary<string, FrameworkElement>();
        private static List<AuditItem> AuditResults = new List<AuditItem>();
        private static List<ProblemDriver> ProblemDrivers = new List<ProblemDriver>();

        private static int PassCount = 0;
        private static int WarnCount = 0;
        private static int FailCount = 0;
        private static int InfoCount = 0;
        private static int AuditScore = 100;
        private static string CurrentFilter = "ALL";
        private static bool IsScanning = false;
        private static bool CancelScan = false;
        private static bool RestartScanRequested = false;

        private static List<TweakDef> TweakCatalog;
        private static List<SoftwareDef> SoftwareCatalog;

        [STAThread]
        public static void Main(string[] args)
        {
            if (args != null)
            {
                for (int i = 0; i < args.Length; i++)
                {
                    string a = (args[i] ?? "").Trim().ToLowerInvariant();
                    if (a == "--dummy" || a == "-dummy" || a == "-dummymode" || a == "--dummymode")
                    {
                        DummyMode = true;
                    }
                }
            }

            try
            {
                InitializePaths();
                OSInfo = DetectOSProfile();
                State = LoadSuiteState();
                BuildCatalogs();
                InitializeWindow();
                MainWindow.ShowDialog();
            }
            catch (Exception ex)
            {
                MessageBox.Show("ASARPCBoost Launch Error:\n\n" + ex.Message, AppBrand, MessageBoxButton.OK, MessageBoxImage.Error);
            }
        }

        private static void InitializePaths()
        {
            string progData = Environment.GetFolderPath(Environment.SpecialFolder.CommonApplicationData);
            string localApp = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
            DataDir = Path.Combine(progData, "ASARPCBoost");
            MirrorDir = Path.Combine(localApp, "ASARPCBoost");
            RegBackupDir = Path.Combine(DataDir, "reg_backups");

            if (DummyMode)
            {
                string tmp = Path.GetTempPath();
                StateFile = Path.Combine(tmp, "ASARPCBoost_Dummy_v6.json");
                MirrorFile = Path.Combine(tmp, "ASARPCBoost_Dummy_v6_mirror.json");
            }
            else
            {
                StateFile = Path.Combine(DataDir, "vault_v6.json");
                MirrorFile = Path.Combine(MirrorDir, "vault_v6_mirror.json");
            }

            string[] dirs = new string[] { DataDir, MirrorDir, RegBackupDir };
            foreach (string d in dirs)
            {
                try { if (!Directory.Exists(d)) Directory.CreateDirectory(d); } catch { }
            }
        }

        private static string ReadEmbeddedText(string resourceName)
        {
            Assembly asm = Assembly.GetExecutingAssembly();
            using (Stream s = asm.GetManifestResourceStream(resourceName))
            {
                if (s == null) throw new Exception("Embedded resource not found: " + resourceName);
                using (StreamReader sr = new StreamReader(s, Encoding.UTF8))
                {
                    return sr.ReadToEnd();
                }
            }
        }

        private static void InitializeWindow()
        {
            string mainXaml = ReadEmbeddedText("MainWindow.xaml");
            using (StringReader sr = new StringReader(mainXaml))
            using (XmlReader xr = XmlReader.Create(sr))
            {
                MainWindow = (Window)XamlReader.Load(xr);
            }

            try
            {
                Assembly asm = Assembly.GetExecutingAssembly();
                using (Stream resStream = asm.GetManifestResourceStream("ASAR.ico"))
                {
                    if (resStream != null)
                    {
                        MemoryStream ms = new MemoryStream();
                        resStream.CopyTo(ms);
                        ms.Position = 0;
                        MainWindow.Icon = BitmapFrame.Create(ms, BitmapCreateOptions.None, BitmapCacheOption.OnLoad);
                    }
                }
            }
            catch { }

            string[] names = new string[] {
                "TitleBar","BtnMin","BtnMax","BtnClose","BadgeDummy","BadgeRestoreOk","TxtBadgeOS",
                "TxtScore","PbScore","TxtMiniStats","TxtVaultSummary","BtnSidebarRestore","BtnSidebarRestartPC",
                "NavAudit","NavStatus","NavDrivers","NavSoftware","NavTweaks","NavMaint","NavReset",
                "ViewAudit","ViewStatus","ViewDrivers","ViewSoftware","ViewTweaks","ViewMaint","ViewReset",
                "BtnStartScan","BtnStopScan","BtnRestartScan","BtnExportHtml","RestoreBanner","TxtRestoreBannerSub","BtnBannerRestore",
                "TxtScanStep","PbScan","CardCpuRam","CardGpuDisp","CardStorage","CardNetDrv",
                "FltAll","FltIssues","FltDrivers","FltTweaks","FltSoftware","BtnNextControl",
                "AuditListPanel","StatusListPanel","DriverListPanel","SoftwareListPanel","TweaksListPanel","MaintListPanel","RevertListPanel",
                "BtnRefreshStatus","BtnWuDriverInstall","BtnInstallAllRuntimes","BtnApplyAllSafeTweaks",
                "BtnRestorePoint","BtnResetAll","BtnClearLog","TxtLog"
            };

            foreach (string n in names)
            {
                object obj = MainWindow.FindName(n);
                if (obj is FrameworkElement) UI[n] = (FrameworkElement)obj;
            }

            WireEvents();

            ((TextBlock)UI["TxtBadgeOS"]).Text = string.Format("{0} {1} | BUILD {2}", OSInfo.Family.ToUpperInvariant(), OSInfo.Arch.ToUpperInvariant(), OSInfo.Build);
            if (DummyMode) UI["BadgeDummy"].Visibility = Visibility.Visible;
            UpdateRestorePointBanner();
            SwitchTab("ViewAudit");

            MainWindow.ContentRendered += delegate(object sender, EventArgs e)
            {
                WriteAppLog(string.Format("{0} v{1} PRO Ready | OS: {2} ({3}) | Admin: {4}", AppBrand, AppVersion, OSInfo.Caption, OSInfo.Family, OSInfo.IsAdmin), "INIT");
                if (DummyMode)
                {
                    WriteAppLog("SIMULATION MODE ACTIVE: No real system changes will be applied.", "DUMMY");
                }
                else if (!OSInfo.IsAdmin)
                {
                    WriteAppLog("WARNING: Administrator privileges not detected. Please run as Administrator for full functionality.", "WARN");
                }
                WriteAppLog("Manual Scan Mode Active: Click 'Start Scan' whenever you want to run the Deep Audit.", "INFO");
                RenderManualScanWelcome();
                RenderAllDynamicViews();
            };
        }

        private static void WireEvents()
        {
            ((Border)UI["TitleBar"]).MouseLeftButtonDown += delegate(object s, MouseButtonEventArgs e)
            {
                try { MainWindow.DragMove(); } catch { }
            };
            ((Button)UI["BtnMin"]).Click += delegate { MainWindow.WindowState = WindowState.Minimized; };
            ((Button)UI["BtnMax"]).Click += delegate
            {
                MainWindow.WindowState = (MainWindow.WindowState == WindowState.Maximized) ? WindowState.Normal : WindowState.Maximized;
            };
            ((Button)UI["BtnClose"]).Click += delegate { MainWindow.Close(); };

            string[,] navPairs = new string[,] {
                { "NavAudit", "ViewAudit" },
                { "NavStatus", "ViewStatus" },
                { "NavDrivers", "ViewDrivers" },
                { "NavSoftware", "ViewSoftware" },
                { "NavTweaks", "ViewTweaks" },
                { "NavMaint", "ViewMaint" },
                { "NavReset", "ViewReset" }
            };

            for (int i = 0; i < navPairs.GetLength(0); i++)
            {
                string viewName = navPairs[i, 1];
                ((Button)UI[navPairs[i, 0]]).Click += delegate { SwitchTab(viewName); };
            }

            ((Button)UI["BtnStartScan"]).Click += delegate { InvokeDeepAnalysis(); };
            ((Button)UI["BtnStopScan"]).Click += delegate
            {
                if (IsScanning)
                {
                    CancelScan = true;
                    RestartScanRequested = false;
                    ((TextBlock)UI["TxtScanStep"]).Text = "Stopping scan cleanly...";
                    WriteAppLog("Stop Scan requested by user...", "WARN");
                }
            };
            ((Button)UI["BtnRestartScan"]).Click += delegate
            {
                if (IsScanning)
                {
                    CancelScan = true;
                    RestartScanRequested = true;
                    ((TextBlock)UI["TxtScanStep"]).Text = "Restarting scan from 0%...";
                    WriteAppLog("Restart Scan requested by user...", "SCAN");
                }
                else
                {
                    InvokeDeepAnalysis();
                }
            };
            ((Button)UI["BtnExportHtml"]).Click += delegate
            {
                if (!string.IsNullOrEmpty(LastReportPath) && File.Exists(LastReportPath))
                {
                    OpenShellTarget(LastReportPath);
                    WriteAppLog("Opened HTML Report: " + LastReportPath, "INFO");
                }
                else
                {
                    WriteAppLog("Please run 'Start Scan' first to generate the HTML Audit Report.", "WARN");
                }
            };

            ((Button)UI["BtnSidebarRestore"]).Click += delegate { InvokeCreateSystemRestorePoint(false, "Manual Backup"); };
            ((Button)UI["BtnSidebarRestartPC"]).Click += delegate { InvokeRestartPC(); };
            ((Button)UI["BtnBannerRestore"]).Click += delegate { InvokeCreateSystemRestorePoint(false, "Manual Backup"); };
            ((Button)UI["BtnRestorePoint"]).Click += delegate { InvokeCreateSystemRestorePoint(false, "Manual Backup"); };

            ((Button)UI["BtnNextControl"]).Click += delegate { SwitchTab("ViewTweaks"); };
            ((Button)UI["BtnRefreshStatus"]).Click += delegate
            {
                RenderStatusDashboard();
                WriteAppLog("Live status refreshed.", "INFO");
            };
            ((Button)UI["BtnWuDriverInstall"]).Click += delegate { InvokeWhqlDriverInstall(); };

            ((Button)UI["BtnInstallAllRuntimes"]).Click += delegate
            {
                if (!AssertRestorePointReady("Install All Missing Core Runtimes")) return;
                List<string> installedNames = GetInstalledSoftwareNames();
                foreach (SoftwareDef sw in SoftwareCatalog)
                {
                    if (TestOSCompatible(sw.SupportedOS, 0) && !TestSoftwareInstalled(sw, installedNames))
                    {
                        InvokeInstallSoftware(sw);
                    }
                }
            };

            ((Button)UI["BtnApplyAllSafeTweaks"]).Click += delegate
            {
                if (!AssertRestorePointReady("Apply All Missing Gaming Tweaks")) return;
                foreach (TweakDef tw in TweakCatalog)
                {
                    if (TestOSCompatible(tw.SupportedOS, tw.MinBuild) && !TestTweakActive(tw))
                    {
                        InvokeApplyTweak(tw);
                    }
                }
            };

            ((Button)UI["BtnResetAll"]).Click += delegate { InvokeResetAllToDefault(); };
            ((Button)UI["BtnClearLog"]).Click += delegate { ((TextBox)UI["TxtLog"]).Clear(); };

            ((Button)UI["FltAll"]).Click += delegate { RenderAuditList("ALL"); };
            ((Button)UI["FltIssues"]).Click += delegate { RenderAuditList("ISSUES"); };
            ((Button)UI["FltDrivers"]).Click += delegate { RenderAuditList("DRIVERS"); };
            ((Button)UI["FltTweaks"]).Click += delegate { RenderAuditList("TWEAKS"); };
            ((Button)UI["FltSoftware"]).Click += delegate { RenderAuditList("SOFTWARE"); };
        }

        private static void DoUiEvents()
        {
            try
            {
                MainWindow.Dispatcher.Invoke(DispatcherPriority.Background, new Action(delegate { }));
            }
            catch { }
        }

        private static void WriteAppLog(string message, string level)
        {
            string ts = DateTime.Now.ToString("HH:mm:ss");
            string line = string.Format("[{0}] [{1}] {2}\r\n", ts, level, message);
            if (UI.ContainsKey("TxtLog"))
            {
                TextBox tb = (TextBox)UI["TxtLog"];
                tb.AppendText(line);
                tb.ScrollToEnd();
            }
            DoUiEvents();
        }

        private static Brush NewBrush(string hex)
        {
            BrushConverter conv = new BrushConverter();
            return (Brush)conv.ConvertFromString(hex);
        }

        private static bool ShowPermissionDialog(string title, string details, string reversible)
        {
            if (string.IsNullOrEmpty(reversible))
            {
                reversible = "Reversible: Yes (Original setting is permanently backed up in the Vault)";
            }

            string modalXaml = ReadEmbeddedText("ModalDialog.xaml");
            Window dlg;
            using (StringReader sr = new StringReader(modalXaml))
            using (XmlReader xr = XmlReader.Create(sr))
            {
                dlg = (Window)XamlReader.Load(xr);
            }
            dlg.Owner = MainWindow;

            ((TextBlock)dlg.FindName("ModTitle")).Text = title;
            ((TextBlock)dlg.FindName("ModDetails")).Text = details;
            ((TextBlock)dlg.FindName("ModReversible")).Text = reversible;
            if (DummyMode)
            {
                ((UIElement)dlg.FindName("ModDummyNote")).Visibility = Visibility.Visible;
            }

            bool answer = false;
            Button btnYes = (Button)dlg.FindName("BtnYes");
            Button btnNo = (Button)dlg.FindName("BtnNo");

            btnYes.Click += delegate
            {
                answer = true;
                dlg.Close();
            };
            btnNo.Click += delegate
            {
                answer = false;
                dlg.Close();
            };

            dlg.ShowDialog();
            if (!answer)
            {
                WriteAppLog("User selected NO for: " + title + " (No changes made).", "CANCEL");
            }
            return answer;
        }

        // ----------------------------------------------------------------------
        // NATIVE SYSTEM HELPERS (ZERO POWERSHELL)
        // ----------------------------------------------------------------------
        private static string RunCommandCapture(string fileName, string arguments, int timeoutMs)
        {
            try
            {
                ProcessStartInfo psi = new ProcessStartInfo();
                psi.FileName = fileName;
                psi.Arguments = arguments;
                psi.UseShellExecute = false;
                psi.CreateNoWindow = true;
                psi.RedirectStandardOutput = true;
                psi.RedirectStandardError = true;
                using (Process p = Process.Start(psi))
                {
                    string output = p.StandardOutput.ReadToEnd();
                    string err = p.StandardError.ReadToEnd();
                    p.WaitForExit(timeoutMs);
                    return output + (string.IsNullOrEmpty(err) ? "" : "\n" + err);
                }
            }
            catch
            {
                return "";
            }
        }

        private static int RunProcessWait(string fileName, string arguments)
        {
            try
            {
                ProcessStartInfo psi = new ProcessStartInfo();
                psi.FileName = fileName;
                psi.Arguments = arguments;
                psi.UseShellExecute = true;
                using (Process p = Process.Start(psi))
                {
                    p.WaitForExit();
                    return p.ExitCode;
                }
            }
            catch
            {
                return -1;
            }
        }

        private static void OpenShellTarget(string target)
        {
            try
            {
                ProcessStartInfo psi = new ProcessStartInfo();
                psi.FileName = target;
                psi.UseShellExecute = true;
                Process.Start(psi);
            }
            catch { }
        }

        private static List<ManagementObject> QueryWmi(string wql, string scopePath)
        {
            List<ManagementObject> list = new List<ManagementObject>();
            try
            {
                ManagementScope scope = new ManagementScope(string.IsNullOrEmpty(scopePath) ? @"\\.\root\cimv2" : scopePath);
                scope.Connect();
                using (ManagementObjectSearcher searcher = new ManagementObjectSearcher(scope, new ObjectQuery(wql)))
                {
                    foreach (ManagementObject mo in searcher.Get())
                    {
                        list.Add(mo);
                    }
                }
            }
            catch { }
            return list;
        }

        private static string GetWmiString(ManagementObject mo, string prop)
        {
            try
            {
                object v = mo[prop];
                return v != null ? v.ToString().Trim() : "";
            }
            catch { return ""; }
        }

        private static ulong GetWmiUInt64(ManagementObject mo, string prop)
        {
            try
            {
                object v = mo[prop];
                return v != null ? Convert.ToUInt64(v) : 0UL;
            }
            catch { return 0UL; }
        }

        private static int GetWmiInt32(ManagementObject mo, string prop, int fallback)
        {
            try
            {
                object v = mo[prop];
                return v != null ? Convert.ToInt32(v) : fallback;
            }
            catch { return fallback; }
        }

        private static RegistryKey OpenRootHive(string hiveName)
        {
            RegistryView view = Environment.Is64BitOperatingSystem ? RegistryView.Registry64 : RegistryView.Registry32;
            if (string.Equals(hiveName, "HKCU", StringComparison.OrdinalIgnoreCase))
            {
                return RegistryKey.OpenBaseKey(RegistryHive.CurrentUser, view);
            }
            return RegistryKey.OpenBaseKey(RegistryHive.LocalMachine, view);
        }

        private static object GetRegValue(string hive, string subKey, string valueName)
        {
            try
            {
                using (RegistryKey root = OpenRootHive(hive))
                using (RegistryKey key = root.OpenSubKey(subKey, false))
                {
                    if (key != null) return key.GetValue(valueName, null);
                }
            }
            catch { }
            return null;
        }

        private static bool TestRegValueExists(string hive, string subKey, string valueName)
        {
            try
            {
                using (RegistryKey root = OpenRootHive(hive))
                using (RegistryKey key = root.OpenSubKey(subKey, false))
                {
                    if (key != null) return key.GetValue(valueName, null) != null;
                }
            }
            catch { }
            return false;
        }

        private static void SetRegValue(string hive, string subKey, string valueName, string valueStr, string regType, bool isHexMaxDword)
        {
            using (RegistryKey root = OpenRootHive(hive))
            using (RegistryKey key = root.CreateSubKey(subKey))
            {
                if (key == null) return;
                if (string.Equals(regType, "DWord", StringComparison.OrdinalIgnoreCase))
                {
                    int intVal;
                    if (isHexMaxDword)
                    {
                        intVal = unchecked((int)0xFFFFFFFF);
                    }
                    else
                    {
                        long parsed;
                        if (!long.TryParse(valueStr, out parsed)) parsed = 0;
                        intVal = unchecked((int)parsed);
                    }
                    key.SetValue(valueName, intVal, RegistryValueKind.DWord);
                }
                else
                {
                    key.SetValue(valueName, valueStr ?? "", RegistryValueKind.String);
                }
            }
        }

        private static void DeleteRegValue(string hive, string subKey, string valueName)
        {
            try
            {
                using (RegistryKey root = OpenRootHive(hive))
                using (RegistryKey key = root.OpenSubKey(subKey, true))
                {
                    if (key != null) key.DeleteValue(valueName, false);
                }
            }
            catch { }
        }

        private static void ExportRegKeySnapshot(string hive, string subKey, string tagName)
        {
            if (DummyMode) return;
            try
            {
                string safeTag = Regex.Replace(tagName, "[^A-Za-z0-9_-]", "_");
                string snapFile = Path.Combine(RegBackupDir, string.Format("{0}_{1}.reg", safeTag, DateTime.Now.ToString("yyyyMMdd_HHmmss")));
                string fullKey = hive + "\\" + subKey;
                RunCommandCapture("reg.exe", string.Format("export \"{0}\" \"{1}\" /y", fullKey, snapFile), 8000);
            }
            catch { }
        }

        private static bool IsWingetAvailable()
        {
            try
            {
                string localWinget = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), @"Microsoft\WindowsApps\winget.exe");
                if (File.Exists(localWinget)) return true;
                string pathEnv = Environment.GetEnvironmentVariable("PATH") ?? "";
                foreach (string dir in pathEnv.Split(';'))
                {
                    if (!string.IsNullOrWhiteSpace(dir))
                    {
                        string candidate = Path.Combine(dir.Trim(), "winget.exe");
                        if (File.Exists(candidate)) return true;
                    }
                }
            }
            catch { }
            return false;
        }

        private static OSProfile DetectOSProfile()
        {
            OSProfile prof = new OSProfile();
            prof.Caption = "Windows";
            prof.Version = "10.0.22621";
            prof.Build = 0;
            prof.Arch = Environment.Is64BitOperatingSystem ? "x64" : "x86";
            prof.Family = "Unknown";

            List<ManagementObject> osList = QueryWmi("SELECT Caption, Version, BuildNumber, TotalVisibleMemorySize, FreePhysicalMemory FROM Win32_OperatingSystem", null);
            if (osList.Count > 0)
            {
                ManagementObject os = osList[0];
                string cap = GetWmiString(os, "Caption");
                if (!string.IsNullOrEmpty(cap)) prof.Caption = cap;
                string ver = GetWmiString(os, "Version");
                if (!string.IsNullOrEmpty(ver)) prof.Version = ver;
                prof.Build = GetWmiInt32(os, "BuildNumber", 0);
                prof.TotalMemKB = GetWmiUInt64(os, "TotalVisibleMemorySize");
                prof.FreeMemKB = GetWmiUInt64(os, "FreePhysicalMemory");
            }

            if (prof.Version.StartsWith("6.1")) prof.Family = "Win7";
            else if (prof.Version.StartsWith("6.2")) prof.Family = "Win8";
            else if (prof.Version.StartsWith("6.3")) prof.Family = "Win81";
            else if (prof.Version.StartsWith("10.0") && prof.Build >= 22000) prof.Family = "Win11";
            else if (prof.Version.StartsWith("10.0")) prof.Family = "Win10";

            prof.HasWinget = (prof.Family == "Win10" || prof.Family == "Win11") && IsWingetAvailable();

            try
            {
                WindowsIdentity id = WindowsIdentity.GetCurrent();
                WindowsPrincipal principal = new WindowsPrincipal(id);
                prof.IsAdmin = principal.IsInRole(WindowsBuiltInRole.Administrator);
            }
            catch { prof.IsAdmin = false; }

            return prof;
        }

        private static VaultState LoadSuiteState()
        {
            VaultState def = new VaultState();
            def.Version = AppVersion;
            def.OSProfile = OSInfo.Family;

            string sourcePath = null;
            if (File.Exists(StateFile)) sourcePath = StateFile;
            else if (File.Exists(MirrorFile)) sourcePath = MirrorFile;

            if (sourcePath != null)
            {
                try
                {
                    string raw = File.ReadAllText(sourcePath, Encoding.UTF8);
                    if (!string.IsNullOrWhiteSpace(raw))
                    {
                        JavaScriptSerializer ser = new JavaScriptSerializer();
                        VaultState loaded = ser.Deserialize<VaultState>(raw);
                        if (loaded != null)
                        {
                            if (loaded.Tweaks == null) loaded.Tweaks = new Dictionary<string, TweakBackup>();
                            if (loaded.Apps == null) loaded.Apps = new Dictionary<string, AppBackup>();
                            return loaded;
                        }
                    }
                }
                catch { }
            }
            return def;
        }

        private static void SaveSuiteState()
        {
            try
            {
                State.Version = AppVersion;
                State.OSProfile = OSInfo.Family;
                JavaScriptSerializer ser = new JavaScriptSerializer();
                string json = ser.Serialize(State);
                File.WriteAllText(StateFile, json, Encoding.UTF8);
                File.WriteAllText(MirrorFile, json, Encoding.UTF8);
                UpdateVaultBadge();
            }
            catch (Exception ex)
            {
                WriteAppLog("Vault save warning: " + ex.Message, "WARN");
            }
        }

        // ----------------------------------------------------------------------
        // CATALOGS (16 GAMING/OS TWEAKS + 5 CORE GAMING RUNTIMES)
        // ----------------------------------------------------------------------
        private static void BuildCatalogs()
        {
            string[] allWin = new string[] { "Win7", "Win8", "Win81", "Win10", "Win11" };
            string[] win8Plus = new string[] { "Win8", "Win81", "Win10", "Win11" };
            string[] win1011 = new string[] { "Win10", "Win11" };
            string[] win11Only = new string[] { "Win11" };

            TweakCatalog = new List<TweakDef>
            {
                new TweakDef {
                    Id = "T01_UltimatePower", Name = "Enable Ultimate Performance Power Plan", Category = "Power & CPU",
                    SupportedOS = win1011, Type = "UltimatePower",
                    Desc = "Unlocks and activates Windows' hidden Ultimate Performance power scheme while backing up your original Power Plan GUID."
                },
                new TweakDef {
                    Id = "T02_MouseAccel", Name = "Disable Mouse Pointer Precision (Raw Input)", Category = "Input Latency",
                    SupportedOS = allWin, Type = "RegMulti", RegHive = "HKCU", RegSubKey = @"Control Panel\Mouse",
                    Keys = new RegKeySpec[] {
                        new RegKeySpec { Name = "MouseSpeed", Value = "0", RegType = "String" },
                        new RegKeySpec { Name = "MouseThreshold1", Value = "0", RegType = "String" },
                        new RegKeySpec { Name = "MouseThreshold2", Value = "0", RegType = "String" }
                    },
                    Desc = "Turns off Enhance Pointer Precision for 1:1 mouse tracking and consistent competitive FPS aim."
                },
                new TweakDef {
                    Id = "T03_GameMode", Name = "Enable Windows Game Mode", Category = "Windows Gaming",
                    SupportedOS = win1011, Type = "RegSingle", RegHive = "HKCU", RegSubKey = @"Software\Microsoft\GameBar",
                    RegName = "AutoGameModeEnabled", RegType = "DWord", TargetValue = "1",
                    Desc = "Limits background Windows Update activity and background tasks during active gameplay."
                },
                new TweakDef {
                    Id = "T04_HAGS", Name = "Enable HAGS (Hardware-Accelerated GPU Scheduling)", Category = "Graphics & Latency",
                    SupportedOS = win1011, MinBuild = 19041, Type = "RegSingle", RegHive = "HKLM", RegSubKey = @"SYSTEM\CurrentControlSet\Control\GraphicsDrivers",
                    RegName = "HwSchMode", RegType = "DWord", TargetValue = "2",
                    Desc = "Enables GPU-side frame scheduling required for modern GPUs and DLSS Frame Generation (reboot required)."
                },
                new TweakDef {
                    Id = "T05_MPO", Name = "Disable MPO (Multi-Plane Overlay - OverlayTestMode=5)", Category = "Graphics & Latency",
                    SupportedOS = win1011, Type = "RegSingle", RegHive = "HKLM", RegSubKey = @"SOFTWARE\Microsoft\Windows\Dwm",
                    RegName = "OverlayTestMode", RegType = "DWord", TargetValue = "5",
                    Desc = "Prevents Alt+Tab FPS drops, black-screen flickering, and Discord/browser hardware acceleration stutters (reboot required)."
                },
                new TweakDef {
                    Id = "T06_WindowedOpt", Name = "Enable Optimizations for Windowed Games", Category = "Graphics & Latency",
                    SupportedOS = win11Only, Type = "WindowedOpt", RegHive = "HKCU", RegSubKey = @"Software\Microsoft\DirectX\UserGpuPreferences",
                    RegName = "DirectXUserGlobalSettings",
                    Desc = "Enables Flip Model presentation for DX10/DX11 borderless windowed games to reduce input latency (Windows 11)."
                },
                new TweakDef {
                    Id = "T07_GameDVR", Name = "Disable Xbox Game DVR / Background Capture", Category = "Windows Gaming",
                    SupportedOS = win1011, Type = "RegMulti", RegHive = "HKCU", RegSubKey = @"System\GameConfigStore",
                    Keys = new RegKeySpec[] { new RegKeySpec { Name = "GameDVR_Enabled", Value = "0", RegType = "DWord" } },
                    ExtraReg = new ExtraRegSpec { Hive = "HKCU", SubKey = @"Software\Microsoft\Windows\CurrentVersion\GameDVR", Name = "AppCaptureEnabled", Value = "0", RegType = "DWord" },
                    Desc = "Disables background screen recording overhead to improve 1% low FPS and frame pacing."
                },
                new TweakDef {
                    Id = "T08_PCIeASPM", Name = "Disable PCIe Link State Power Management (ASPM Off)", Category = "Power & Stability",
                    SupportedOS = allWin, Type = "PowerCfg", SubGroup = "SUB_PCIEXPRESS", Setting = "ASPM", PowerTarget = 0,
                    Desc = "Prevents the GPU and NVMe SSD from entering PCIe power-saving states that can cause stutters or disconnects."
                },
                new TweakDef {
                    Id = "T09_UsbSuspend", Name = "Disable USB Selective Suspend", Category = "Power & Latency",
                    SupportedOS = allWin, Type = "PowerCfg", SubGroup = "2a737441-1930-4402-8d77-b2bebba308a3", Setting = "48e6b7a6-50f5-4782-a5d4-53bb8f07e226", PowerTarget = 0,
                    Desc = "Prevents micro-disconnects and wake latency on high-polling-rate gaming mice (1000-8000Hz) and USB headsets."
                },
                new TweakDef {
                    Id = "T10_CpuMaxState", Name = "Set Processor Maximum State to 100% (AC Power)", Category = "Power & CPU",
                    SupportedOS = allWin, Type = "PowerCfg", SubGroup = "SUB_PROCESSOR", Setting = "PROCTHROTTLEMAX", PowerTarget = 100,
                    Desc = "Ensures CPU Turbo Boost is never artificially capped below 100% on AC power."
                },
                new TweakDef {
                    Id = "T11_NativeTimer", Name = "Use Native TSC Timer (Disable Forced HPET in BCD)", Category = "DPC Latency",
                    SupportedOS = allWin, Type = "BcdHpet",
                    Desc = "Removes forced 'useplatformclock Yes' so Windows uses the lowest-latency native TSC hardware timer."
                },
                new TweakDef {
                    Id = "T12_NetThrottling", Name = "Disable Multimedia Network Throttling Index", Category = "Network Latency",
                    SupportedOS = allWin, Type = "RegSingle", RegHive = "HKLM", RegSubKey = @"SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile",
                    RegName = "NetworkThrottlingIndex", RegType = "DWord", TargetValue = "-1", IsHexMaxDword = true,
                    Desc = "Disables Windows multimedia network packet throttling during gaming sessions."
                },
                new TweakDef {
                    Id = "T13_MMCSSGames", Name = "Set MMCSS Games GPU & Scheduling Priority (High)", Category = "CPU/GPU Scheduling",
                    SupportedOS = allWin, Type = "RegMulti", RegHive = "HKLM", RegSubKey = @"SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games",
                    Keys = new RegKeySpec[] {
                        new RegKeySpec { Name = "GPU Priority", Value = "8", RegType = "DWord" },
                        new RegKeySpec { Name = "Priority", Value = "6", RegType = "DWord" },
                        new RegKeySpec { Name = "Scheduling Category", Value = "High", RegType = "String" }
                    },
                    Desc = "Assigns High CPU and GPU scheduling priority to games in the Windows Multimedia Class Scheduler."
                },
                new TweakDef {
                    Id = "T14_FastStartup", Name = "Disable Windows Fast Startup (Clean Cold Boot)", Category = "Kernel & Driver Stability",
                    SupportedOS = win8Plus, Type = "RegSingle", RegHive = "HKLM", RegSubKey = @"SYSTEM\CurrentControlSet\Control\Session Manager\Power",
                    RegName = "HiberbootEnabled", RegType = "DWord", TargetValue = "0",
                    Desc = "Ensures a clean kernel, driver, and network initialization on every shutdown instead of resuming a stale hibernate image."
                },
                new TweakDef {
                    Id = "T15_Hibernation", Name = "Disable Hibernation (Free SSD Space & Reduce NVMe Wear)", Category = "Storage",
                    SupportedOS = allWin, Type = "Hibernate",
                    Desc = "Removes hiberfil.sys on desktop gaming PCs to reclaim gigabytes of SSD space and reduce unnecessary writes."
                },
                new TweakDef {
                    Id = "T16_CrossDevice", Name = "Disable Cross-Device Resume Background Policy", Category = "Debloat",
                    SupportedOS = win1011, Type = "RegMulti", RegHive = "HKLM", RegSubKey = @"SOFTWARE\Policies\Microsoft\Windows\System",
                    Keys = new RegKeySpec[] { new RegKeySpec { Name = "EnableCdp", Value = "0", RegType = "DWord" } },
                    ExtraReg = new ExtraRegSpec { Hive = "HKCU", SubKey = @"Software\Microsoft\Windows\CurrentVersion\CrossDeviceResume\Configuration", Name = "IsResumeAllowed", Value = "0", RegType = "DWord" },
                    Desc = "Disables Cross-Device Resume and mobile background sync overhead at the policy level."
                }
            };

            SoftwareCatalog = new List<SoftwareDef>
            {
                new SoftwareDef {
                    Id = "SW01_VCRedistX64", Name = "Microsoft Visual C++ 2015-2022 Redistributable (x64)", Category = "Core Gaming Runtime",
                    SupportedOS = allWin, WingetId = "Microsoft.VCRedist.2015+.x64",
                    UrlWin1011 = "https://aka.ms/vs/17/release/vc_redist.x64.exe", UrlLegacy = "https://aka.ms/vs/17/release/vc_redist.x64.exe",
                    Detector = "VC64",
                    Desc = "Mandatory 64-bit C++ runtime DLLs required by modern PC games and anti-cheat engines."
                },
                new SoftwareDef {
                    Id = "SW02_VCRedistX86", Name = "Microsoft Visual C++ 2015-2022 Redistributable (x86)", Category = "Core Gaming Runtime",
                    SupportedOS = allWin, WingetId = "Microsoft.VCRedist.2015+.x86",
                    UrlWin1011 = "https://aka.ms/vs/17/release/vc_redist.x86.exe", UrlLegacy = "https://aka.ms/vs/17/release/vc_redist.x86.exe",
                    Detector = "VC86",
                    Desc = "Required 32-bit C++ runtime for game launchers (Steam, Riot Client) and legacy titles."
                },
                new SoftwareDef {
                    Id = "SW03_DirectX", Name = "DirectX End-User Runtime (Legacy DX9/10/11 DLLs)", Category = "Core Gaming Runtime",
                    SupportedOS = allWin, WingetId = "Microsoft.DirectX",
                    UrlWin1011 = "https://www.microsoft.com/en-us/download/details.aspx?id=35", UrlLegacy = "https://www.microsoft.com/en-us/download/details.aspx?id=35",
                    Detector = "DirectX",
                    Desc = "Resolves missing d3dx9_43.dll and xinput1_3.dll game launch errors."
                },
                new SoftwareDef {
                    Id = "SW04_DotNetDesktop", Name = "Microsoft .NET Desktop Runtime (8.0+ x64)", Category = "Core System Runtime",
                    SupportedOS = win1011, WingetId = "Microsoft.DotNet.DesktopRuntime.8",
                    UrlWin1011 = "https://dotnet.microsoft.com/en-us/download/dotnet/8.0", UrlLegacy = "https://dotnet.microsoft.com/en-us/download/dotnet/6.0",
                    Detector = "DotNet8Plus",
                    Desc = "Required for modern Windows 10/11 gaming utilities and desktop companion applications."
                },
                new SoftwareDef {
                    Id = "SW05_WebView2", Name = "Microsoft Edge WebView2 Runtime", Category = "Core System Runtime",
                    SupportedOS = win1011, WingetId = "Microsoft.EdgeWebView2Runtime",
                    UrlWin1011 = "https://developer.microsoft.com/en-us/microsoft-edge/webview2/", UrlLegacy = "https://developer.microsoft.com/en-us/microsoft-edge/webview2/",
                    Detector = "WebView2",
                    Desc = "Required by modern Windows apps and game launchers even when Microsoft Edge is uninstalled."
                }
            };
        }

        private static bool TestOSCompatible(string[] supportedOS, int minBuild)
        {
            if (supportedOS == null || !supportedOS.Contains(OSInfo.Family)) return false;
            if (minBuild > 0 && OSInfo.Build < minBuild) return false;
            return true;
        }

        private static List<string> GetInstalledSoftwareNames()
        {
            List<string> names = new List<string>();
            string[,] keys = new string[,] {
                { "HKLM", @"SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall" },
                { "HKLM", @"SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall" },
                { "HKCU", @"SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall" }
            };

            for (int i = 0; i < keys.GetLength(0); i++)
            {
                try
                {
                    using (RegistryKey root = OpenRootHive(keys[i, 0]))
                    using (RegistryKey baseKey = root.OpenSubKey(keys[i, 1], false))
                    {
                        if (baseKey == null) continue;
                        foreach (string sub in baseKey.GetSubKeyNames())
                        {
                            try
                            {
                                using (RegistryKey sk = baseKey.OpenSubKey(sub, false))
                                {
                                    if (sk == null) continue;
                                    object dn = sk.GetValue("DisplayName");
                                    if (dn != null && !string.IsNullOrWhiteSpace(dn.ToString()))
                                    {
                                        names.Add(dn.ToString());
                                    }
                                }
                            }
                            catch { }
                        }
                    }
                }
                catch { }
            }
            return names;
        }

        private static bool TestSoftwareInstalled(SoftwareDef sw, List<string> installedNames)
        {
            if (DummyMode && State.Apps.ContainsKey(sw.Id))
            {
                return State.Apps[sw.Id].InstalledByTool;
            }

            string sysRoot = Environment.GetEnvironmentVariable("SystemRoot") ?? @"C:\Windows";
            switch (sw.Detector)
            {
                case "VC64":
                {
                    object r1 = GetRegValue("HKLM", @"SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64", "Installed");
                    object r2 = GetRegValue("HKLM", @"SOFTWARE\WOW6432Node\Microsoft\VisualStudio\14.0\VC\Runtimes\x64", "Installed");
                    if ((r1 != null && Convert.ToInt32(r1) == 1) || (r2 != null && Convert.ToInt32(r2) == 1)) return true;
                    if (File.Exists(Path.Combine(sysRoot, @"System32\vcruntime140_1.dll"))) return true;
                    foreach (string n in installedNames)
                    {
                        if (Regex.IsMatch(n, @"Visual C\+\+.*(2015|2017|2019|2022|2026).*x64", RegexOptions.IgnoreCase)) return true;
                    }
                    return false;
                }
                case "VC86":
                {
                    object r1 = GetRegValue("HKLM", @"SOFTWARE\WOW6432Node\Microsoft\VisualStudio\14.0\VC\Runtimes\x86", "Installed");
                    object r2 = GetRegValue("HKLM", @"SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x86", "Installed");
                    if ((r1 != null && Convert.ToInt32(r1) == 1) || (r2 != null && Convert.ToInt32(r2) == 1)) return true;
                    if (File.Exists(Path.Combine(sysRoot, @"SysWOW64\vcruntime140.dll")) || (!Environment.Is64BitOperatingSystem && File.Exists(Path.Combine(sysRoot, @"System32\vcruntime140.dll")))) return true;
                    foreach (string n in installedNames)
                    {
                        if (Regex.IsMatch(n, @"Visual C\+\+.*(2015|2017|2019|2022|2026).*x86", RegexOptions.IgnoreCase)) return true;
                    }
                    return false;
                }
                case "DirectX":
                {
                    return File.Exists(Path.Combine(sysRoot, @"System32\d3dx9_43.dll")) ||
                           File.Exists(Path.Combine(sysRoot, @"SysWOW64\d3dx9_43.dll")) ||
                           File.Exists(Path.Combine(sysRoot, @"System32\xinput1_3.dll")) ||
                           File.Exists(Path.Combine(sysRoot, @"SysWOW64\xinput1_3.dll"));
                }
                case "DotNet8Plus":
                {
                    string dnDir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), @"dotnet\shared\Microsoft.WindowsDesktop.App");
                    if (Directory.Exists(dnDir))
                    {
                        foreach (string dir in Directory.GetDirectories(dnDir))
                        {
                            string fn = Path.GetFileName(dir);
                            if (Regex.IsMatch(fn, @"^(8|9|10|11)\.")) return true;
                        }
                    }
                    foreach (string n in installedNames)
                    {
                        if (Regex.IsMatch(n, @"Windows Desktop Runtime - (8|9|10|11)\.", RegexOptions.IgnoreCase)) return true;
                    }
                    return false;
                }
                case "WebView2":
                {
                    string[,] wvKeys = new string[,] {
                        { "HKLM", @"SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}" },
                        { "HKLM", @"SOFTWARE\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}" },
                        { "HKCU", @"Software\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}" }
                    };
                    for (int i = 0; i < wvKeys.GetLength(0); i++)
                    {
                        object pv = GetRegValue(wvKeys[i, 0], wvKeys[i, 1], "pv");
                        if (pv != null && !string.IsNullOrWhiteSpace(pv.ToString()) && pv.ToString() != "0.0.0.0") return true;
                    }
                    foreach (string n in installedNames)
                    {
                        if (Regex.IsMatch(n, @"Edge WebView2 Runtime", RegexOptions.IgnoreCase)) return true;
                    }
                    return false;
                }
            }
            return false;
        }

        private static void GetActivePowerSchemeInfo(out string guid, out string name)
        {
            guid = "";
            name = "";
            string outStr = RunCommandCapture("powercfg.exe", "/getactivescheme", 6000);
            Match mg = Regex.Match(outStr, @"([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})");
            if (mg.Success) guid = mg.Groups[1].Value;
            Match mn = Regex.Match(outStr, @"\((.+)\)");
            if (mn.Success) name = mn.Groups[1].Value;
            else name = outStr.Trim();
        }

        private static int? GetPowerCfgAcValue(string subGroup, string setting)
        {
            string outStr = RunCommandCapture("powercfg.exe", string.Format("/query SCHEME_CURRENT {0} {1}", subGroup, setting), 6000);
            Match m = Regex.Match(outStr, @"Current AC Power Setting Index:\s+0x([0-9a-fA-F]+)");
            if (m.Success)
            {
                return Convert.ToInt32(m.Groups[1].Value, 16);
            }
            return null;
        }

        private static bool TestTweakActive(TweakDef tw)
        {
            if (DummyMode && State.Tweaks.ContainsKey(tw.Id))
            {
                return State.Tweaks[tw.Id].Applied;
            }

            switch (tw.Id)
            {
                case "T01_UltimatePower":
                {
                    string g, n;
                    GetActivePowerSchemeInfo(out g, out n);
                    return Regex.IsMatch(n, @"Ultimate Performance|High performance|Bitsum", RegexOptions.IgnoreCase);
                }
                case "T02_MouseAccel":
                {
                    object ms = GetRegValue("HKCU", @"Control Panel\Mouse", "MouseSpeed");
                    return ms != null && ms.ToString() == "0";
                }
                case "T03_GameMode":
                {
                    object gm = GetRegValue("HKCU", @"Software\Microsoft\GameBar", "AutoGameModeEnabled");
                    return gm == null || Convert.ToInt32(gm) == 1;
                }
                case "T04_HAGS":
                {
                    object hags = GetRegValue("HKLM", @"SYSTEM\CurrentControlSet\Control\GraphicsDrivers", "HwSchMode");
                    if (hags != null && Convert.ToInt32(hags) == 2) return true;
                    if (hags == null && OSInfo.Family == "Win11") return true;
                    return false;
                }
                case "T05_MPO":
                {
                    object mpo = GetRegValue("HKLM", @"SOFTWARE\Microsoft\Windows\Dwm", "OverlayTestMode");
                    return mpo != null && Convert.ToInt32(mpo) == 5;
                }
                case "T06_WindowedOpt":
                {
                    object dx = GetRegValue("HKCU", @"Software\Microsoft\DirectX\UserGpuPreferences", "DirectXUserGlobalSettings");
                    if (dx != null && dx.ToString().IndexOf("SwapEffectUpgradeEnable=0", StringComparison.OrdinalIgnoreCase) >= 0) return false;
                    return true;
                }
                case "T07_GameDVR":
                {
                    object d1 = GetRegValue("HKCU", @"System\GameConfigStore", "GameDVR_Enabled");
                    object d2 = GetRegValue("HKCU", @"Software\Microsoft\Windows\CurrentVersion\GameDVR", "AppCaptureEnabled");
                    return (d1 == null || Convert.ToInt32(d1) == 0) && (d2 == null || Convert.ToInt32(d2) == 0);
                }
                case "T11_NativeTimer":
                {
                    if (!OSInfo.IsAdmin) return true;
                    string bcd = RunCommandCapture("bcdedit.exe", "/enum {current}", 6000);
                    return !Regex.IsMatch(bcd, @"useplatformclock\s+Yes", RegexOptions.IgnoreCase);
                }
                case "T12_NetThrottling":
                {
                    object nt = GetRegValue("HKLM", @"SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile", "NetworkThrottlingIndex");
                    if (nt == null) return false;
                    long lv = Convert.ToInt64(nt);
                    return lv == -1L || lv == 4294967295L;
                }
                case "T13_MMCSSGames":
                {
                    object gp = GetRegValue("HKLM", @"SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games", "GPU Priority");
                    object pr = GetRegValue("HKLM", @"SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games", "Priority");
                    object sc = GetRegValue("HKLM", @"SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games", "Scheduling Category");
                    return gp != null && Convert.ToInt32(gp) >= 8 &&
                           pr != null && Convert.ToInt32(pr) >= 6 &&
                           sc != null && string.Equals(sc.ToString(), "High", StringComparison.OrdinalIgnoreCase);
                }
                case "T14_FastStartup":
                {
                    object fs = GetRegValue("HKLM", @"SYSTEM\CurrentControlSet\Control\Session Manager\Power", "HiberbootEnabled");
                    object hb = GetRegValue("HKLM", @"SYSTEM\CurrentControlSet\Control\Power", "HibernateEnabled");
                    return (fs != null && Convert.ToInt32(fs) == 0) || (hb != null && Convert.ToInt32(hb) == 0);
                }
                case "T15_Hibernation":
                {
                    object hb = GetRegValue("HKLM", @"SYSTEM\CurrentControlSet\Control\Power", "HibernateEnabled");
                    string sysDrive = Environment.GetEnvironmentVariable("SystemDrive") ?? "C:";
                    return (hb != null && Convert.ToInt32(hb) == 0) || !File.Exists(sysDrive + @"\hiberfil.sys");
                }
                case "T16_CrossDevice":
                {
                    object cdp = GetRegValue("HKLM", @"SOFTWARE\Policies\Microsoft\Windows\System", "EnableCdp");
                    object res = GetRegValue("HKCU", @"Software\Microsoft\Windows\CurrentVersion\CrossDeviceResume\Configuration", "IsResumeAllowed");
                    return cdp != null && Convert.ToInt32(cdp) == 0 && (res == null || Convert.ToInt32(res) == 0);
                }
            }

            if (tw.Type == "PowerCfg")
            {
                int? val = GetPowerCfgAcValue(tw.SubGroup, tw.Setting);
                return val.HasValue && val.Value == tw.PowerTarget;
            }
            return false;
        }

        private static void GetDriverVendorInfo(string pnpId, string deviceName, string boardMfr, out string vendor, out string vendorUrl, out string catalogUrl, out string hardwareId)
        {
            bool isLegacy = (OSInfo.Family == "Win7" || OSInfo.Family == "Win8" || OSInfo.Family == "Win81");
            if (Regex.IsMatch(pnpId, "VEN_10DE", RegexOptions.IgnoreCase) || Regex.IsMatch(deviceName, "NVIDIA", RegexOptions.IgnoreCase))
            {
                vendor = "NVIDIA"; vendorUrl = "https://www.nvidia.com/en-in/drivers/";
            }
            else if (Regex.IsMatch(pnpId, "VEN_1002|VEN_1022", RegexOptions.IgnoreCase) || Regex.IsMatch(deviceName, "AMD|Radeon", RegexOptions.IgnoreCase))
            {
                vendor = "AMD"; vendorUrl = "https://www.amd.com/en/support/download/drivers.html";
            }
            else if (Regex.IsMatch(pnpId, "VEN_8086", RegexOptions.IgnoreCase) || Regex.IsMatch(deviceName, "Intel", RegexOptions.IgnoreCase))
            {
                vendor = "Intel";
                vendorUrl = isLegacy ? "https://www.intel.com/content/www/us/en/download-center/home.html" : "https://www.intel.com/content/www/us/en/support/detect.html";
            }
            else if (Regex.IsMatch(pnpId, "VEN_10EC", RegexOptions.IgnoreCase) || Regex.IsMatch(deviceName, "Realtek", RegexOptions.IgnoreCase))
            {
                vendor = "Realtek"; vendorUrl = "https://www.realtek.com/Download/Index?cate_id=193";
            }
            else if (Regex.IsMatch(boardMfr, "ASUS", RegexOptions.IgnoreCase))
            {
                vendor = "ASUS Support"; vendorUrl = "https://www.asus.com/support/download-center/";
            }
            else if (Regex.IsMatch(boardMfr, "MSI", RegexOptions.IgnoreCase))
            {
                vendor = "MSI Support"; vendorUrl = "https://www.msi.com/support/download";
            }
            else if (Regex.IsMatch(boardMfr, "Giga", RegexOptions.IgnoreCase))
            {
                vendor = "Gigabyte Support"; vendorUrl = "https://www.gigabyte.com/Support";
            }
            else if (Regex.IsMatch(boardMfr, "ASRock", RegexOptions.IgnoreCase))
            {
                vendor = "ASRock Support"; vendorUrl = "https://www.asrock.com/support/";
            }
            else
            {
                vendor = "Microsoft Catalog"; vendorUrl = "https://www.catalog.update.microsoft.com/Home.aspx";
            }

            hardwareId = deviceName;
            Match mPci = Regex.Match(pnpId, @"(PCI\\VEN_[0-9A-F]{4}&DEV_[0-9A-F]{4})", RegexOptions.IgnoreCase);
            Match mUsb = Regex.Match(pnpId, @"(USB\\VID_[0-9A-F]{4}&PID_[0-9A-F]{4})", RegexOptions.IgnoreCase);
            if (mPci.Success) hardwareId = mPci.Groups[1].Value;
            else if (mUsb.Success) hardwareId = mUsb.Groups[1].Value;

            catalogUrl = "https://www.catalog.update.microsoft.com/Search.aspx?q=" + Uri.EscapeDataString(hardwareId);
        }

        // ----------------------------------------------------------------------
        // STEP 0: NATIVE WMI SYSTEM RESTORE POINT & PC RESTART
        // ----------------------------------------------------------------------
        private static bool InvokeCreateSystemRestorePoint(bool fromMandatoryGate, string targetAction)
        {
            string title = fromMandatoryGate ? "Step 0 Mandatory: Create Restore Point First" : "Create Windows System Restore Point (Manual)";
            string msg = fromMandatoryGate
                ? string.Format("You are about to run: '{0}'.\n\nA Windows System Restore Point is required before modifying any system settings. Click YES to create a Restore Point first - selecting NO cancels the action.", targetAction)
                : "Name: ASARPCBoost_Backup\n\nA Windows System Restore Point will be created now. In addition, our Permanent Dual-Backup Vault saves each tweak individually for 1-click rollback.";

            if (!ShowPermissionDialog(title, msg, "Mandatory Safety Snapshot (Windows System Restore)")) return false;

            if (DummyMode)
            {
                State.RestorePointCreated = true;
                State.RestorePointDate = DateTime.Now.ToString("yyyy-MM-dd HH:mm");
                SaveSuiteState();
                UpdateRestorePointBanner();
                WriteAppLog("[SIMULATION] System Restore Point 'ASARPCBoost_Backup' created successfully.", "SUCCESS");
                return true;
            }

            WriteAppLog("Creating Windows System Restore Point 'ASARPCBoost_Backup' (15-30 seconds)...", "BACKUP");
            bool createdOk = false;
            string lastErr = "";

            try
            {
                // Allow back-to-back restore point creation without 24-hour cooldown block
                SetRegValue("HKLM", @"SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore", "SystemRestorePointCreationFrequency", "0", "DWord", false);

                ManagementScope srScope = new ManagementScope(@"\\.\root\default");
                srScope.Connect();
                using (ManagementClass srClass = new ManagementClass(srScope, new ManagementPath("SystemRestore"), new ObjectGetOptions()))
                {
                    try
                    {
                        string sysDrive = (Environment.GetEnvironmentVariable("SystemDrive") ?? "C:") + "\\";
                        srClass.InvokeMethod("Enable", new object[] { sysDrive });
                    }
                    catch { }

                    ManagementBaseObject inParams = srClass.GetMethodParameters("CreateRestorePoint");
                    inParams["Description"] = "ASARPCBoost_Backup";
                    inParams["EventType"] = (uint)100;        // BEGIN_SYSTEM_CHANGE
                    inParams["RestorePointType"] = (uint)12;  // MODIFY_SETTINGS
                    ManagementBaseObject outParams = srClass.InvokeMethod("CreateRestorePoint", inParams, null);
                    uint ret = outParams != null && outParams["ReturnValue"] != null ? Convert.ToUInt32(outParams["ReturnValue"]) : 1U;
                    if (ret == 0U) createdOk = true;
                    else lastErr = "WMI SystemRestore ReturnCode: " + ret;
                }
            }
            catch (Exception ex)
            {
                lastErr = ex.Message;
            }

            if (createdOk)
            {
                State.RestorePointCreated = true;
                State.RestorePointDate = DateTime.Now.ToString("yyyy-MM-dd HH:mm");
                SaveSuiteState();
                UpdateRestorePointBanner();
                WriteAppLog("Windows System Restore Point 'ASARPCBoost_Backup' created successfully!", "SUCCESS");
                return true;
            }
            else
            {
                WriteAppLog("Failed to create Restore Point (ensure Admin privileges and System Protection is enabled on C:): " + lastErr, "ERROR");
                return false;
            }
        }

        private static bool AssertRestorePointReady(string actionLabel)
        {
            if (State.RestorePointCreated) return true;
            bool ok = InvokeCreateSystemRestorePoint(true, actionLabel);
            if (!ok)
            {
                WriteAppLog(string.Format("BLOCKED: '{0}' was cancelled. Creating a Restore Point first is mandatory.", actionLabel), "BLOCK");
                return false;
            }
            return true;
        }

        private static void InvokeRestartPC()
        {
            string msg = "Your PC will restart in 5 seconds.\n\nPlease save all open games, browser tabs, and files first. Clicking YES will immediately initiate a clean Windows reboot.";
            if (!ShowPermissionDialog("Restart PC Now?", msg, "Clean Windows Reboot (5-Second Countdown)")) return;

            if (DummyMode)
            {
                WriteAppLog("[SIMULATION] PC Restart command simulated (shutdown /r /t 5) - Real PC will not restart.", "DUMMY");
                return;
            }

            WriteAppLog("Initiating clean Windows PC Restart in 5 seconds...", "SYSTEM");
            try
            {
                ProcessStartInfo psi = new ProcessStartInfo();
                psi.FileName = "shutdown.exe";
                psi.Arguments = "/r /t 5 /c \"Restarting PC via ASARPCBoost - Ringer Studio\"";
                psi.CreateNoWindow = true;
                psi.UseShellExecute = false;
                Process.Start(psi);
            }
            catch (Exception ex)
            {
                WriteAppLog("Restart trigger error: " + ex.Message, "ERROR");
            }
        }

        private static void UpdateRestorePointBanner()
        {
            if (State.RestorePointCreated)
            {
                UI["BadgeRestoreOk"].Visibility = Visibility.Visible;
                ((TextBlock)UI["TxtRestoreBannerSub"]).Text = string.Format("Last Restore Point Created: {0} | Permanent Dual-Vault Backup Active.", State.RestorePointDate);
                ((Button)UI["BtnBannerRestore"]).Content = "Create New Restore Point";
            }
            else
            {
                UI["BadgeRestoreOk"].Visibility = Visibility.Collapsed;
            }
        }

        // ----------------------------------------------------------------------
        // PHASE 1: 9-STAGE MANUAL DEEP GAMING AUDIT (100% READ-ONLY)
        // ----------------------------------------------------------------------
        private static void AddAuditResult(string category, string check, string value, string status, string advice)
        {
            if (status == "PASS") PassCount++;
            else if (status == "WARN") WarnCount++;
            else if (status == "FAIL") FailCount++;
            else InfoCount++;

            AuditResults.Add(new AuditItem
            {
                Category = category,
                Check = check,
                Value = value,
                Status = status,
                Advice = advice
            });
        }

        private static void SetScanProgress(int pct, string stepText)
        {
            ((ProgressBar)UI["PbScan"]).Value = pct;
            ((TextBlock)UI["TxtScanStep"]).Text = stepText;
            DoUiEvents();
        }

        private static void TestScanStopped()
        {
            DoUiEvents();
            if (CancelScan) throw new ScanCancelledException();
        }

        private static int CountSystemEvents7Days(string xpathQuery)
        {
            int count = 0;
            try
            {
                EventLogQuery query = new EventLogQuery("System", PathType.LogName, xpathQuery);
                using (EventLogReader reader = new EventLogReader(query))
                {
                    EventRecord rec;
                    while ((rec = reader.ReadEvent()) != null)
                    {
                        count++;
                        rec.Dispose();
                    }
                }
            }
            catch { }
            return count;
        }

        private static string EscapeHtml(string text)
        {
            if (string.IsNullOrEmpty(text)) return "";
            return text.Replace("&", "&amp;").Replace("<", "&lt;").Replace(">", "&gt;").Replace("\"", "&quot;").Replace("'", "&#39;");
        }

        private static string ExportHtmlAuditReport()
        {
            string scoreColor = AuditScore >= 85 ? "#22c55e" : (AuditScore >= 65 ? "#f59e0b" : "#ef4444");
            string ts = DateTime.Now.ToString("dd MMM yyyy, hh:mm tt", CultureInfo.InvariantCulture);
            StringBuilder rows = new StringBuilder();
            foreach (AuditItem r in AuditResults)
            {
                string bc = r.Status.ToLowerInvariant();
                rows.AppendFormat("<tr><td class='cat'>{0}</td><td class='chk'>{1}</td><td class='val'>{2}</td><td><span class='badge {3}'>{4}</span></td><td class='adv'>{5}</td></tr>\n",
                    EscapeHtml(r.Category), EscapeHtml(r.Check), EscapeHtml(r.Value), bc, EscapeHtml(r.Status), EscapeHtml(r.Advice));
            }

            string html = "<!DOCTYPE html>\n<html lang=\"en\"><head><meta charset=\"UTF-8\"><title>ASARPCBoost - Deep Gaming Audit Report</title>\n" +
                "<style>" +
                "body{background:#080c14;color:#e2e8f0;font-family:'Segoe UI',sans-serif;padding:26px;margin:0}" +
                ".wrap{max-width:1280px;margin:0 auto}" +
                ".hdr{display:flex;justify-content:space-between;align-items:center;background:#111827;border:1px solid #1f2937;border-radius:14px;padding:22px 28px;margin-bottom:20px}" +
                ".hdr h1{margin:0;font-size:24px;color:#3fa0ed}" +
                ".hdr p{margin:6px 0 0;color:#94a3b8;font-size:13px}" +
                ".score{border:2px solid " + scoreColor + ";border-radius:12px;padding:12px 24px;text-align:center}" +
                ".score .n{font-size:34px;font-weight:800;color:" + scoreColor + "}" +
                "table{width:100%;border-collapse:collapse;background:#111827;border:1px solid #1f2937;border-radius:12px;overflow:hidden}" +
                "th{background:#161f33;color:#94a3b8;text-align:left;padding:12px 14px;font-size:12px;text-transform:uppercase}" +
                "td{padding:11px 14px;border-top:1px solid #1f2937;font-size:13px}" +
                ".cat{color:#c084fc;font-weight:600}.chk{color:#f8fafc;font-weight:600}.val{font-family:Consolas,monospace;color:#cbd5e1}.adv{color:#94a3b8}" +
                ".badge{padding:3px 9px;border-radius:999px;font-size:11px;font-weight:700}" +
                ".pass{background:rgba(34,197,94,.15);color:#4ade80}.warn{background:rgba(245,158,11,.15);color:#fbbf24}.fail{background:rgba(239,68,68,.15);color:#f87171}.info{background:rgba(63,160,237,.15);color:#3fa0ed}" +
                "</style></head><body><div class=\"wrap\">" +
                "<div class=\"hdr\"><div><h1>ASARPCBoost - Ringer Studio (v6.0 PRO) - Deep Gaming Audit</h1>" +
                "<p>Generated: " + EscapeHtml(ts) + " | OS: " + EscapeHtml(OSInfo.Caption) + " (" + EscapeHtml(OSInfo.Family) + ") | Host: " + EscapeHtml(Environment.MachineName) + "</p></div>" +
                "<div class=\"score\"><div class=\"n\">" + AuditScore + "/100</div><div style=\"font-size:11px;color:#94a3b8\">GAMING READINESS</div></div></div>" +
                "<table><thead><tr><th>Category</th><th>Check</th><th>Detected Value</th><th>Status</th><th>Engineering Note</th></tr></thead><tbody>" +
                rows.ToString() + "</tbody></table></div></body></html>";

            string outFile = DummyMode
                ? Path.Combine(Path.GetTempPath(), "ASARPCBoost_DummyReport.html")
                : Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Desktop), "ASARPCBoost_Audit_Report.html");

            File.WriteAllText(outFile, html, Encoding.UTF8);
            LastReportPath = outFile;
            return outFile;
        }

        private static void InvokeDeepAnalysis()
        {
            if (IsScanning)
            {
                WriteAppLog("A scan is already running. Click 'Stop Scan' to cancel or 'Restart Scan' to restart from 0%.", "INFO");
                return;
            }

            IsScanning = true;
            CancelScan = false;
            UI["BtnStartScan"].IsEnabled = false;
            UI["BtnStopScan"].IsEnabled = true;

            AuditResults.Clear();
            ProblemDrivers.Clear();
            PassCount = 0; WarnCount = 0; FailCount = 0; InfoCount = 0;

            WriteAppLog("Starting Full A-to-Z Gaming & System Audit (100% Read-Only)...", "SCAN");

            try
            {
                TestScanStopped();
                // [1/9] OS & Compatibility
                SetScanProgress(10, "[1/9] Detecting Windows Version & Multi-OS Guard...");
                AddAuditResult("OS Profile", "Operating System",
                    string.Format("{0} | Build {1} ({2}) | Guard: {3}", OSInfo.Caption, OSInfo.Build, OSInfo.Arch, OSInfo.Family),
                    "INFO",
                    string.Format("Only {0}-compatible tweaks and runtimes will be enabled.", OSInfo.Family));

                TestScanStopped();
                // [2/9] Hardware, BIOS, RAM, GPU, Anti-Cheat
                SetScanProgress(22, "[2/9] Scanning CPU, Motherboard/BIOS, RAM XMP, GPU VRAM & Anti-Cheat...");

                string cpuShort = "Unknown CPU";
                List<ManagementObject> cpus = QueryWmi("SELECT Name, NumberOfCores, NumberOfLogicalProcessors, MaxClockSpeed FROM Win32_Processor", null);
                if (cpus.Count > 0)
                {
                    ManagementObject cpu = cpus[0];
                    cpuShort = string.Format("{0} ({1}C/{2}T)", GetWmiString(cpu, "Name"), GetWmiInt32(cpu, "NumberOfCores", 0), GetWmiInt32(cpu, "NumberOfLogicalProcessors", 0));
                    AddAuditResult("Hardware & BIOS", "Processor (CPU)", cpuShort, "INFO", "Max Base Clock: " + GetWmiInt32(cpu, "MaxClockSpeed", 0) + " MHz.");
                }

                List<ManagementObject> boards = QueryWmi("SELECT Manufacturer, Product FROM Win32_BaseBoard", null);
                List<ManagementObject> biosList = QueryWmi("SELECT SMBIOSBIOSVersion, ReleaseDate FROM Win32_BIOS", null);
                string boardMfr = boards.Count > 0 ? GetWmiString(boards[0], "Manufacturer") : "Unknown";
                string boardProd = boards.Count > 0 ? GetWmiString(boards[0], "Product") : "Unknown";
                string biosVer = biosList.Count > 0 ? GetWmiString(biosList[0], "SMBIOSBIOSVersion") : "Unknown";
                string biosDate = "";
                if (biosList.Count > 0)
                {
                    try
                    {
                        string rawDt = GetWmiString(biosList[0], "ReleaseDate");
                        if (!string.IsNullOrEmpty(rawDt)) biosDate = ManagementDateTimeConverter.ToDateTime(rawDt).ToString("yyyy-MM-dd");
                    }
                    catch { }
                }
                AddAuditResult("Hardware & BIOS", "Motherboard & BIOS",
                    string.Format("{0} {1} | BIOS: {2}{3}", boardMfr, boardProd, biosVer, string.IsNullOrEmpty(biosDate) ? "" : " (" + biosDate + ")"),
                    "INFO", "Keeping your BIOS up to date improves DDR5/DDR4 RAM training and NVMe stability.");

                List<ManagementObject> ramSticks = QueryWmi("SELECT Capacity, ConfiguredClockSpeed, Speed, SMBIOSMemoryType FROM Win32_PhysicalMemory", null);
                string ramShort = "Unknown RAM";
                if (ramSticks.Count > 0)
                {
                    ulong totalBytes = 0;
                    List<int> speeds = new List<int>();
                    int memType = GetWmiInt32(ramSticks[0], "SMBIOSMemoryType", 0);
                    foreach (ManagementObject s in ramSticks)
                    {
                        totalBytes += GetWmiUInt64(s, "Capacity");
                        int ccs = GetWmiInt32(s, "ConfiguredClockSpeed", 0);
                        int spd = GetWmiInt32(s, "Speed", 0);
                        if (ccs > 0) speeds.Add(ccs);
                        else if (spd > 0) speeds.Add(spd);
                    }
                    long totalGB = (long)Math.Round(totalBytes / 1073741824.0);
                    string uniqSpeed = string.Join("/", speeds.Distinct().Select(x => x.ToString()).ToArray());
                    int minSpeed = speeds.Count > 0 ? speeds.Min() : 0;
                    bool isDDR5 = (memType == 34) || (minSpeed >= 4800);
                    ramShort = string.Format("{0}GB ({1}x @ {2}MHz)", totalGB, ramSticks.Count, uniqSpeed);

                    if (ramSticks.Count == 1)
                    {
                        AddAuditResult("Hardware & BIOS", "RAM Configuration", ramShort, "FAIL", "Single-channel RAM significantly limits gaming FPS. Use dual-channel memory.");
                    }
                    else if (isDDR5 && minSpeed <= 4800)
                    {
                        AddAuditResult("Hardware & BIOS", "RAM Speed (XMP/EXPO)", ramShort, "WARN", "DDR5 appears to be running at base 4800 MHz. Enable XMP/EXPO in BIOS if supported.");
                    }
                    else if (!isDDR5 && minSpeed > 0 && minSpeed <= 2666)
                    {
                        AddAuditResult("Hardware & BIOS", "RAM Speed (XMP/EXPO)", ramShort, "WARN", "DDR4 appears to be running at JEDEC base speed. Check XMP/DOCP in BIOS.");
                    }
                    else
                    {
                        AddAuditResult("Hardware & BIOS", "RAM Configuration", ramShort, "PASS", "Multi-channel and optimized memory speed detected.");
                    }
                }
                ((TextBlock)UI["CardCpuRam"]).Text = cpuShort + "\n" + ramShort;

                List<ManagementObject> gpus = QueryWmi("SELECT Name, DriverVersion, DriverDate, CurrentHorizontalResolution, CurrentVerticalResolution, CurrentRefreshRate, MaxRefreshRate FROM Win32_VideoController", null);
                List<ManagementObject> realGpus = new List<ManagementObject>();
                string gpuTile = "No Discrete GPU";
                foreach (ManagementObject gpu in gpus)
                {
                    string gName = GetWmiString(gpu, "Name");
                    if (Regex.IsMatch(gName, "Microsoft Basic|Virtual|Parsec|Remote", RegexOptions.IgnoreCase)) continue;
                    realGpus.Add(gpu);

                    string vramText = "";
                    string drvDateStr = "";
                    int daysOld = 0;
                    try
                    {
                        string rawGd = GetWmiString(gpu, "DriverDate");
                        if (!string.IsNullOrEmpty(rawGd))
                        {
                            DateTime gdt = ManagementDateTimeConverter.ToDateTime(rawGd);
                            drvDateStr = gdt.ToString("yyyy-MM-dd");
                            daysOld = (int)Math.Round((DateTime.Now - gdt).TotalDays);
                        }
                    }
                    catch { }

                    try
                    {
                        using (RegistryKey root = OpenRootHive("HKLM"))
                        using (RegistryKey clsKey = root.OpenSubKey(@"SYSTEM\ControlSet001\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}", false))
                        {
                            if (clsKey != null)
                            {
                                foreach (string sub in clsKey.GetSubKeyNames())
                                {
                                    if (!Regex.IsMatch(sub, @"^\d{4}$")) continue;
                                    using (RegistryKey ak = clsKey.OpenSubKey(sub, false))
                                    {
                                        if (ak == null) continue;
                                        object descObj = ak.GetValue("DriverDesc");
                                        object memObj = ak.GetValue("HardwareInformation.qwMemorySize");
                                        if (descObj != null && string.Equals(descObj.ToString(), gName, StringComparison.OrdinalIgnoreCase) && memObj != null)
                                        {
                                            ulong vramBytes = 0;
                                            if (memObj is byte[])
                                            {
                                                byte[] b = (byte[])memObj;
                                                if (b.Length >= 8) vramBytes = BitConverter.ToUInt64(b, 0);
                                                else if (b.Length >= 4) vramBytes = BitConverter.ToUInt32(b, 0);
                                            }
                                            else
                                            {
                                                vramBytes = Convert.ToUInt64(memObj);
                                            }
                                            if (vramBytes > 0) vramText = " | VRAM: " + Math.Round(vramBytes / 1073741824.0) + " GB";
                                            break;
                                        }
                                    }
                                }
                            }
                        }
                    }
                    catch { }

                    gpuTile = gName + vramText;
                    string gSt = daysOld > 180 ? "WARN" : "PASS";
                    string gAdv = daysOld > 180
                        ? string.Format("GPU driver is {0} days old. Consider updating to the latest stable driver.", daysOld)
                        : string.Format("GPU driver is up to date ({0} days old).", daysOld);
                    AddAuditResult("Hardware & BIOS", "Graphics Card (GPU)",
                        string.Format("{0}{1} | Driver: {2}{3}", gName, vramText, GetWmiString(gpu, "DriverVersion"), string.IsNullOrEmpty(drvDateStr) ? "" : " (" + drvDateStr + ")"),
                        gSt, gAdv);
                }

                if (OSInfo.Family == "Win10" || OSInfo.Family == "Win11")
                {
                    object sbVal = GetRegValue("HKLM", @"SYSTEM\CurrentControlSet\Control\SecureBoot\State", "UEFISecureBootEnabled");
                    if (sbVal != null)
                    {
                        if (Convert.ToInt32(sbVal) == 1) AddAuditResult("Hardware & BIOS", "Secure Boot (UEFI)", "Enabled", "PASS", "Ready for Riot Vanguard and modern kernel anti-cheat systems.");
                        else AddAuditResult("Hardware & BIOS", "Secure Boot (UEFI)", "Disabled", "WARN", "Enable Secure Boot in UEFI BIOS for modern competitive anti-cheats.");
                    }

                    List<ManagementObject> tpms = QueryWmi("SELECT IsEnabled_InitialValue, IsActivated_InitialValue FROM Win32_Tpm", @"\\.\root\CIMV2\Security\MicrosoftTpm");
                    if (tpms.Count > 0)
                    {
                        bool en = false;
                        try { en = Convert.ToBoolean(tpms[0]["IsEnabled_InitialValue"]) && Convert.ToBoolean(tpms[0]["IsActivated_InitialValue"]); } catch { }
                        if (en) AddAuditResult("Hardware & BIOS", "TPM 2.0", "Present & Ready", "PASS", "Windows 11 and anti-cheat requirements satisfied.");
                        else AddAuditResult("Hardware & BIOS", "TPM 2.0", "Not Ready", "WARN", "Enable fTPM (AMD) or PTT (Intel) in BIOS.");
                    }

                    List<ManagementObject> dgs = QueryWmi("SELECT VirtualizationBasedSecurityStatus FROM Win32_DeviceGuard", @"\\.\root\Microsoft\Windows\DeviceGuard");
                    object hvciObj = GetRegValue("HKLM", @"SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity", "Enabled");
                    string vbsSt = (dgs.Count > 0 && GetWmiInt32(dgs[0], "VirtualizationBasedSecurityStatus", 0) == 2) ? "Running" : "Off";
                    string hvciSt = (hvciObj != null && Convert.ToInt32(hvciObj) == 1) ? "ON" : "OFF";
                    AddAuditResult("Windows Gaming", "VBS & Core Isolation (HVCI)", string.Format("VBS: {0} | HVCI: {1}", vbsSt, hvciSt), "INFO",
                        "Some anti-cheats (such as Vanguard or Faceit) may require HVCI ON; keep it enabled if required by your games.");
                }

                TestScanStopped();
                // [3/9] Deep Device Manager Driver Audit
                SetScanProgress(35, "[3/9] Deep Scanning Device Manager for Missing / Error Drivers...");
                Dictionary<int, string> errCodeMap = new Dictionary<int, string> {
                    { 1, "Not configured properly" }, { 10, "Device cannot start" }, { 18, "Reinstall drivers" },
                    { 22, "Device disabled" }, { 28, "Drivers not installed (Missing)" }, { 31, "Cannot load driver" }, { 43, "Device reported problems" }
                };

                List<ManagementObject> badDevices = QueryWmi("SELECT Name, ConfigManagerErrorCode, PNPDeviceID FROM Win32_PnPEntity WHERE ConfigManagerErrorCode <> 0", null);
                if (DummyMode && badDevices.Count == 0)
                {
                    string v, vu, cu, hwid;
                    string simPnp = @"PCI\VEN_8086&DEV_7A68&SUBSYS_88821043&REV_11\3&11583659&0&B0";
                    GetDriverVendorInfo(simPnp, "PCI Simple Communications Controller (Simulated)", boardMfr, out v, out vu, out cu, out hwid);
                    ProblemDrivers.Add(new ProblemDriver {
                        Name = "PCI Simple Communications Controller (Simulated)", ErrorCode = 28, ErrorText = "Drivers not installed (Missing)",
                        PNPId = simPnp, HardwareId = hwid, Vendor = v, VendorUrl = vu, CatalogUrl = cu
                    });
                    AddAuditResult("Drivers", "Problem Device: PCI Simple Communications Controller (Simulated)",
                        string.Format("Code 28 (Drivers not installed) | HWID: {0}", hwid), "FAIL",
                        "Open Tab [3. Missing Drivers] for 1-Click WHQL Install or official catalog/vendor links.");
                }
                else if (badDevices.Count == 0)
                {
                    AddAuditResult("Drivers", "Device Manager Deep Scan", "0 Missing / Error Drivers", "PASS", "All detected hardware devices have healthy drivers installed.");
                }
                else
                {
                    foreach (ManagementObject dev in badDevices)
                    {
                        int code = GetWmiInt32(dev, "ConfigManagerErrorCode", 0);
                        if (code == 0) continue;
                        string dName = GetWmiString(dev, "Name");
                        if (string.IsNullOrEmpty(dName)) dName = "Unknown Device";
                        string pnpId = GetWmiString(dev, "PNPDeviceID");
                        string errDesc = errCodeMap.ContainsKey(code) ? errCodeMap[code] : ("Error Code " + code);
                        string v, vu, cu, hwid;
                        GetDriverVendorInfo(pnpId, dName, boardMfr, out v, out vu, out cu, out hwid);

                        ProblemDrivers.Add(new ProblemDriver {
                            Name = dName, ErrorCode = code, ErrorText = errDesc, PNPId = pnpId,
                            HardwareId = hwid, Vendor = v, VendorUrl = vu, CatalogUrl = cu
                        });
                        string sev = (code == 22) ? "WARN" : "FAIL";
                        AddAuditResult("Drivers", "Problem Device: " + dName,
                            string.Format("Code {0} ({1}) | HWID: {2}", code, errDesc, hwid), sev,
                            "Open Tab [3. Missing Drivers] for 1-Click WHQL Install or official catalog/vendor links.");
                    }
                }

                TestScanStopped();
                // [4/9] All 16 Gaming, Power & OS Tweaks Audit
                SetScanProgress(48, string.Format("[4/9] Auditing Gaming, Power & Latency Tweaks ({0})...", OSInfo.Family));
                string[] optionalIds = new string[] { "T12_NetThrottling", "T13_MMCSSGames", "T14_FastStartup", "T15_Hibernation", "T16_CrossDevice" };
                foreach (TweakDef tw in TweakCatalog)
                {
                    if (!TestOSCompatible(tw.SupportedOS, tw.MinBuild))
                    {
                        AddAuditResult("Tweaks", tw.Name, string.Format("Skipped (Not applicable to {0})", OSInfo.Family), "INFO", "OS-Guard safely skipped an incompatible tweak.");
                        continue;
                    }
                    bool isAct = TestTweakActive(tw);
                    if (isAct)
                    {
                        string detail = "Optimal / Enabled";
                        if (tw.Id == "T01_UltimatePower")
                        {
                            string pg, pn;
                            GetActivePowerSchemeInfo(out pg, out pn);
                            detail = "Active: " + pn;
                        }
                        AddAuditResult("Tweaks", tw.Name, detail, "PASS", tw.Desc);
                    }
                    else
                    {
                        string st = optionalIds.Contains(tw.Id) ? "INFO" : "WARN";
                        AddAuditResult("Tweaks", tw.Name, "Default / Not Applied", st, "Apply safely with Yes/No confirmation in Tab [5. Gaming & OS Tweaks].");
                    }
                }

                TestScanStopped();
                // [5/9] Display Resolution & Refresh Rate
                SetScanProgress(58, "[5/9] Checking Monitor Resolution & Refresh Rate...");
                string dispTile = "Display N/A";
                foreach (ManagementObject gpu in realGpus)
                {
                    int hRes = GetWmiInt32(gpu, "CurrentHorizontalResolution", 0);
                    int vRes = GetWmiInt32(gpu, "CurrentVerticalResolution", 0);
                    int curHz = GetWmiInt32(gpu, "CurrentRefreshRate", 0);
                    int maxHz = GetWmiInt32(gpu, "MaxRefreshRate", curHz);
                    if (hRes > 0 && curHz > 0)
                    {
                        string res = string.Format("{0}x{1}", hRes, vRes);
                        dispTile = string.Format("{0} @ {1}Hz", res, curHz);
                        if (curHz < maxHz && maxHz > 60)
                        {
                            AddAuditResult("Display", "Resolution & Refresh Rate",
                                string.Format("{0} @ {1}Hz (Max: {2}Hz)", res, curHz, maxHz), "FAIL",
                                string.Format("Monitor is running below its maximum refresh rate. Set {0}Hz in Windows Display Settings.", maxHz));
                        }
                        else
                        {
                            AddAuditResult("Display", "Resolution & Refresh Rate",
                                string.Format("{0} @ {1}Hz (Max: {2}Hz)", res, curHz, maxHz), "PASS",
                                "Monitor is running at its optimal high refresh rate.");
                        }
                    }
                }
                ((TextBlock)UI["CardGpuDisp"]).Text = gpuTile + "\n" + dispTile;

                TestScanStopped();
                // [6/9] Storage SMART Health, Free Space & 7-Day Stability Logs
                SetScanProgress(70, "[6/9] Inspecting SSD/NVMe Health, Free Space & 7-Day Crash Logs...");
                int diskCount = 0;
                List<ManagementObject> physDisks = QueryWmi("SELECT DeviceId, FriendlyName, Size, HealthStatus, BusType, MediaType FROM MSFT_PhysicalDisk", @"\\.\root\Microsoft\Windows\Storage");
                Dictionary<string, ManagementObject> relMap = new Dictionary<string, ManagementObject>();
                List<ManagementObject> relCounters = QueryWmi("SELECT DeviceId, Temperature, Wear, ReadErrorsUncorrected, WriteErrorsUncorrected FROM MSFT_StorageReliabilityCounter", @"\\.\root\Microsoft\Windows\Storage");
                foreach (ManagementObject rc in relCounters)
                {
                    string did = GetWmiString(rc, "DeviceId");
                    if (!string.IsNullOrEmpty(did) && !relMap.ContainsKey(did)) relMap[did] = rc;
                }

                if (physDisks.Count > 0)
                {
                    diskCount = physDisks.Count;
                    foreach (ManagementObject d in physDisks)
                    {
                        string did = GetWmiString(d, "DeviceId");
                        string fname = GetWmiString(d, "FriendlyName");
                        long sizeGB = (long)Math.Round(GetWmiUInt64(d, "Size") / 1073741824.0);
                        int hCode = GetWmiInt32(d, "HealthStatus", 0);
                        string hText = (hCode == 0) ? "Healthy" : (hCode == 1 ? "Warning" : "Unhealthy");
                        string extra = "";
                        if (relMap.ContainsKey(did))
                        {
                            ManagementObject rc = relMap[did];
                            int temp = GetWmiInt32(rc, "Temperature", 0);
                            int wear = GetWmiInt32(rc, "Wear", -1);
                            ulong rErr = GetWmiUInt64(rc, "ReadErrorsUncorrected");
                            ulong wErr = GetWmiUInt64(rc, "WriteErrorsUncorrected");
                            if (temp > 0) extra += " | Temp: " + temp + " C";
                            if (wear >= 0) extra += " | Wear: " + wear + "%";
                            if (rErr > 0 || wErr > 0) extra += string.Format(" | Errors(R/W): {0}/{1}", rErr, wErr);
                        }
                        string st = (hCode == 0) ? "PASS" : "FAIL";
                        AddAuditResult("Storage & Logs", "Disk: " + fname, string.Format("{0}GB | {1}{2}", sizeGB, hText, extra), st, "Physical storage drive health verified.");
                    }
                }
                else
                {
                    List<ManagementObject> legacyDisks = QueryWmi("SELECT Model, Size, Status FROM Win32_DiskDrive", null);
                    diskCount = legacyDisks.Count;
                    foreach (ManagementObject d in legacyDisks)
                    {
                        string model = GetWmiString(d, "Model");
                        long sizeGB = (long)Math.Round(GetWmiUInt64(d, "Size") / 1073741824.0);
                        string stTxt = GetWmiString(d, "Status");
                        string st = string.Equals(stTxt, "OK", StringComparison.OrdinalIgnoreCase) ? "PASS" : "WARN";
                        AddAuditResult("Storage & Logs", "Disk: " + model, string.Format("{0}GB | {1}", sizeGB, stTxt), st, "Drive health status retrieved via WMI.");
                    }
                }

                foreach (DriveInfo di in DriveInfo.GetDrives())
                {
                    if (di.DriveType != DriveType.Fixed || !di.IsReady || di.TotalSize <= 0) continue;
                    double usedPct = Math.Round(((double)(di.TotalSize - di.AvailableFreeSpace) / di.TotalSize) * 100.0, 1);
                    double freeGB = Math.Round(di.AvailableFreeSpace / 1073741824.0, 1);
                    string st = usedPct >= 90 ? "FAIL" : (usedPct >= 80 ? "WARN" : "PASS");
                    AddAuditResult("Storage & Logs", "Drive " + di.Name.TrimEnd('\\') + " Free Space",
                        string.Format("{0} GB Free ({1}% Used)", freeGB, usedPct), st,
                        "Maintain at least 15-20% free space for sustained SSD write performance.");
                }

                int nvmeCount = CountSystemEvents7Days("*[System[Provider[@Name='stornvme'] and (EventID=11 or EventID=129) and TimeCreated[timediff(@SystemTime) <= 604800000]]]");
                int wheaCount = CountSystemEvents7Days("*[System[Provider[@Name='Microsoft-Windows-WHEA-Logger'] and TimeCreated[timediff(@SystemTime) <= 604800000]]]");
                int gpuCrashCount = CountSystemEvents7Days("*[System[(Provider[@Name='Display'] or Provider[@Name='nvlddmkm'] or Provider[@Name='amdkmdag']) and (Level=2 or Level=3) and TimeCreated[timediff(@SystemTime) <= 604800000]]]");
                int kp41Count = CountSystemEvents7Days("*[System[Provider[@Name='Microsoft-Windows-Kernel-Power'] and EventID=41 and TimeCreated[timediff(@SystemTime) <= 604800000]]]");

                AddAuditResult("Storage & Logs", "NVMe Errors (stornvme 11/129 - 7d)", nvmeCount + " errors",
                    nvmeCount > 0 ? "FAIL" : "PASS",
                    nvmeCount > 0 ? "NVMe controller resets or disconnects detected in the past 7 days." : "NVMe storage subsystem is 100% stable.");

                AddAuditResult("Storage & Logs", "GPU Driver Crashes (7d)", gpuCrashCount + " events",
                    gpuCrashCount > 0 ? "WARN" : "PASS",
                    gpuCrashCount > 0 ? "GPU TDR resets or driver crashes occurred in the past 7 days." : "GPU driver stability is clean with zero crashes.");

                AddAuditResult("Storage & Logs", "WHEA Hardware Errors (7d)", wheaCount + " errors",
                    wheaCount > 0 ? "FAIL" : "PASS",
                    wheaCount > 0 ? "Hardware error detected (check CPU voltage, RAM XMP stability, or PCIe lanes in Event Viewer)." : "Zero CPU, RAM, or PCIe hardware errors.");

                AddAuditResult("Storage & Logs", "Unexpected Shutdowns (KP-41, 7d)", kp41Count + " events",
                    kp41Count > 0 ? "WARN" : "PASS",
                    kp41Count > 0 ? "Hard reboot or sudden power loss detected within the past 7 days." : "Zero unexpected power loss events.");

                ((TextBlock)UI["CardStorage"]).Text = string.Format("{0} Drive(s) Scanned\nWHEA: {1} | NVMe: {2} | KP41: {3}", diskCount, wheaCount, nvmeCount, kp41Count);

                TestScanStopped();
                // [7/9] Network Adapter & Ping/Jitter
                SetScanProgress(80, "[7/9] Checking Ethernet/Wi-Fi Link Speed & Live Ping/Jitter...");
                try
                {
                    foreach (NetworkInterface ni in NetworkInterface.GetAllNetworkInterfaces())
                    {
                        if (ni.OperationalStatus != OperationalStatus.Up) continue;
                        if (ni.NetworkInterfaceType == NetworkInterfaceType.Loopback || ni.NetworkInterfaceType == NetworkInterfaceType.Tunnel) continue;
                        if (Regex.IsMatch(ni.Description, "Virtual|Hyper-V|VMware|VPN|TAP|Loopback|Bluetooth", RegexOptions.IgnoreCase)) continue;

                        bool isWifi = ni.NetworkInterfaceType == NetworkInterfaceType.Wireless80211 || Regex.IsMatch(ni.Name + " " + ni.Description, "Wi-Fi|Wireless", RegexOptions.IgnoreCase);
                        long speedMbps = ni.Speed > 0 ? (ni.Speed / 1000000L) : 0;
                        string speedLabel = speedMbps >= 1000 ? string.Format("{0:0.##} Gbps", speedMbps / 1000.0) : (speedMbps + " Mbps");

                        if (isWifi)
                        {
                            AddAuditResult("Network", "Active Adapter (" + ni.Name + ")", "Wi-Fi | Link: " + speedLabel, "WARN", "Wired Ethernet is strongly recommended over Wi-Fi for competitive FPS games.");
                        }
                        else if (speedMbps > 0 && speedMbps <= 100)
                        {
                            AddAuditResult("Network", "Active Adapter (" + ni.Name + ")", "Ethernet | Link: " + speedLabel, "WARN", "Ethernet link is capped at 100 Mbps. Check your Cat6 cable or Gigabit router port.");
                        }
                        else
                        {
                            AddAuditResult("Network", "Active Adapter (" + ni.Name + ")", "Ethernet | Link: " + speedLabel, "PASS", "Full Gigabit+ wired Ethernet connection is active.");
                        }
                    }
                }
                catch { }

                string netTile = "Offline / Blocked";
                List<long> pingTimes = new List<long>();
                using (Ping pinger = new Ping())
                {
                    for (int pi = 0; pi < 4; pi++)
                    {
                        TestScanStopped();
                        try
                        {
                            PingReply rep = pinger.Send("1.1.1.1", 1500);
                            if (rep != null && rep.Status == IPStatus.Success)
                            {
                                pingTimes.Add(rep.RoundtripTime);
                            }
                        }
                        catch { }
                    }
                }
                if (pingTimes.Count > 0)
                {
                    double avg = Math.Round(pingTimes.Average(), 1);
                    long jit = pingTimes.Max() - pingTimes.Min();
                    double loss = Math.Round(((4.0 - pingTimes.Count) / 4.0) * 100.0, 0);
                    netTile = string.Format("Ping: {0}ms | Jitter: {1}ms", avg, jit);
                    string st = (loss > 0 || jit > 15) ? "FAIL" : ((avg > 45 || jit > 5) ? "WARN" : "PASS");
                    AddAuditResult("Network", "Ping & Jitter (1.1.1.1)",
                        string.Format("Avg: {0}ms | Jitter: {1}ms | Loss: {2}%", avg, jit, loss), st,
                        "Zero packet loss and low jitter ensure smooth online hit registration.");
                }
                else
                {
                    AddAuditResult("Network", "Ping & Jitter (1.1.1.1)", "No Response", "WARN", "Check your internet connection or ICMP firewall rules.");
                }
                ((TextBlock)UI["CardNetDrv"]).Text = string.Format("Missing Drivers: {0}\n{1}", ProblemDrivers.Count, netTile);

                TestScanStopped();
                // [8/9] Background Bloat, RAM Usage, Startup & Pending Reboot
                SetScanProgress(89, "[8/9] Auditing Background Processes, Idle RAM & Startup Apps...");
                Process[] procs = Process.GetProcesses();
                int procCount = procs.Length;

                List<ManagementObject> osNowList = QueryWmi("SELECT TotalVisibleMemorySize, FreePhysicalMemory FROM Win32_OperatingSystem", null);
                double totRamGB = 0, usedRamGB = 0, ramPct = 0;
                if (osNowList.Count > 0)
                {
                    ulong totKB = GetWmiUInt64(osNowList[0], "TotalVisibleMemorySize");
                    ulong freeKB = GetWmiUInt64(osNowList[0], "FreePhysicalMemory");
                    totRamGB = Math.Round(totKB / 1048576.0, 1);
                    usedRamGB = Math.Round((totKB - freeKB) / 1048576.0, 1);
                    ramPct = totRamGB > 0 ? Math.Round((usedRamGB / totRamGB) * 100.0, 1) : 0;
                }

                AddAuditResult("Bloat & Startup", "Running Processes", procCount + " processes active", procCount > 240 ? "WARN" : "PASS",
                    "Fewer background processes keep 1% low FPS smooth and reduce scheduling interrupts.");
                AddAuditResult("Bloat & Startup", "Idle RAM Usage", string.Format("{0} GB / {1} GB ({2}%)", usedRamGB, totRamGB, ramPct),
                    ramPct > 50 ? "WARN" : "PASS", "Close heavy browsers or unused apps before launching competitive games.");

                Dictionary<string, long> ramByName = new Dictionary<string, long>(StringComparer.OrdinalIgnoreCase);
                HashSet<string> uniqueProcNames = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
                foreach (Process pr in procs)
                {
                    try
                    {
                        string pn = pr.ProcessName;
                        uniqueProcNames.Add(pn);
                        long ws = pr.WorkingSet64;
                        if (ramByName.ContainsKey(pn)) ramByName[pn] += ws;
                        else ramByName[pn] = ws;
                    }
                    catch { }
                }
                var top5 = ramByName.OrderByDescending(kv => kv.Value).Take(5)
                    .Select(kv => string.Format("{0} ({1}MB)", kv.Key, Math.Round(kv.Value / 1048576.0))).ToArray();
                AddAuditResult("Bloat & Startup", "Top 5 RAM Processes", string.Join(", ", top5), "INFO",
                    "Review and close any non-essential heavy applications before gaming.");

                string[] watchList = new string[] {
                    "WidgetService","Widgets","OneDrive","Teams","ms-teams","CrossDeviceResume","PhoneExperienceHost",
                    "GameBar","ArmouryCrate","L-Connect","iCUE","Overwolf","WallpaperEngine","msedge"
                };
                List<string> runningBloat = new List<string>();
                foreach (string w in watchList)
                {
                    if (uniqueProcNames.Contains(w)) runningBloat.Add(w);
                }
                if (runningBloat.Count > 0)
                {
                    AddAuditResult("Bloat & Startup", "Background / Overlay Apps", string.Join(", ", runningBloat.ToArray()), "WARN",
                        "These background utilities or overlays can consume CPU cycles or add frame-time spikes.");
                }
                else
                {
                    AddAuditResult("Bloat & Startup", "Background / Overlay Apps", "Clean (None detected)", "PASS",
                        "Your background environment is clean and minimal.");
                }

                List<string> startupItems = new List<string>();
                string[,] runKeys = new string[,] {
                    { "HKCU", @"Software\Microsoft\Windows\CurrentVersion\Run" },
                    { "HKLM", @"SOFTWARE\Microsoft\Windows\CurrentVersion\Run" }
                };
                for (int i = 0; i < runKeys.GetLength(0); i++)
                {
                    try
                    {
                        using (RegistryKey root = OpenRootHive(runKeys[i, 0]))
                        using (RegistryKey rk = root.OpenSubKey(runKeys[i, 1], false))
                        {
                            if (rk != null)
                            {
                                foreach (string vn in rk.GetValueNames())
                                {
                                    if (!string.IsNullOrWhiteSpace(vn) && !startupItems.Contains(vn)) startupItems.Add(vn);
                                }
                            }
                        }
                    }
                    catch { }
                }
                AddAuditResult("Bloat & Startup", string.Format("Startup Apps ({0})", startupItems.Count),
                    startupItems.Count > 0 ? string.Join(", ", startupItems.ToArray()) : "None",
                    startupItems.Count > 10 ? "WARN" : "PASS",
                    "Disable unnecessary startup entries via Task Manager > Startup Apps.");

                bool pendingReboot = false;
                try
                {
                    using (RegistryKey root = OpenRootHive("HKLM"))
                    using (RegistryKey pk = root.OpenSubKey(@"SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired", false))
                    {
                        pendingReboot = (pk != null);
                    }
                }
                catch { }
                AddAuditResult("Bloat & Startup", "Windows Update Pending Reboot",
                    pendingReboot ? "Yes (Reboot Required)" : "No", pendingReboot ? "WARN" : "PASS",
                    "Restart your PC when a Windows Update reboot is pending to clear staged files.");

                TestScanStopped();
                // [9/9] Core Gaming Runtimes ONLY
                SetScanProgress(96, "[9/9] Verifying Core Gaming Runtimes (Exact Registry & DLL Check)...");
                List<string> instNames = GetInstalledSoftwareNames();
                foreach (SoftwareDef sw in SoftwareCatalog)
                {
                    if (!TestOSCompatible(sw.SupportedOS, 0))
                    {
                        AddAuditResult("Core Runtimes", sw.Name, string.Format("Skipped (Not for {0})", OSInfo.Family), "INFO", "OS-Guard active.");
                        continue;
                    }
                    if (TestSoftwareInstalled(sw, instNames))
                    {
                        AddAuditResult("Core Runtimes", sw.Name, "Installed & Verified", "PASS", sw.Desc);
                    }
                    else
                    {
                        AddAuditResult("Core Runtimes", sw.Name, "Not Installed", "WARN", "Install in one click via Tab [4. Core Gaming Runtimes].");
                    }
                }

                // Finalize Score & Export HTML
                int totalScored = PassCount + WarnCount + FailCount;
                AuditScore = totalScored > 0 ? (int)Math.Round(((PassCount + (WarnCount * 0.5)) / totalScored) * 100.0) : 100;
                string scoreHex = AuditScore >= 85 ? "#22C55E" : (AuditScore >= 65 ? "#F59E0B" : "#EF4444");

                TextBlock txtScore = (TextBlock)UI["TxtScore"];
                txtScore.Text = AuditScore + " / 100";
                txtScore.Foreground = NewBrush(scoreHex);
                ProgressBar pbScore = (ProgressBar)UI["PbScore"];
                pbScore.Value = AuditScore;
                pbScore.Foreground = NewBrush(scoreHex);
                ((TextBlock)UI["TxtMiniStats"]).Text = string.Format("PASS: {0} | WARN: {1} | FAIL: {2}", PassCount, WarnCount, FailCount);

                TestScanStopped();
                ExportHtmlAuditReport();
                SetScanProgress(100, string.Format("Deep Scan Complete! Score: {0}/100 | HTML Report Saved to Desktop.", AuditScore));
                WriteAppLog(string.Format("Full Audit Complete: Score {0}/100 | PASS: {1} | WARN: {2} | FAIL: {3}", AuditScore, PassCount, WarnCount, FailCount), "DONE");

                RenderAuditList(CurrentFilter);
                RenderAllDynamicViews();
            }
            catch (ScanCancelledException)
            {
                SetScanProgress(0, "Scan Stopped by User - Click 'Start Scan' or 'Restart Scan' anytime.");
                WriteAppLog("Deep Scan stopped by user.", "WARN");
                if (AuditResults.Count > 0) RenderAuditList(CurrentFilter);
                else RenderManualScanWelcome();
            }
            catch (Exception ex)
            {
                WriteAppLog("Scan error: " + ex.Message, "ERROR");
            }
            finally
            {
                IsScanning = false;
                UI["BtnStartScan"].IsEnabled = true;
                UI["BtnStopScan"].IsEnabled = false;
                if (RestartScanRequested)
                {
                    RestartScanRequested = false;
                    InvokeDeepAnalysis();
                }
            }
        }

        // ----------------------------------------------------------------------
        // UI COMPONENT BUILDERS & TAB RENDERERS
        // ----------------------------------------------------------------------
        private static Border NewPillBadge(string text, string bgHex, string fgHex, string borderHex)
        {
            Border b = new Border();
            b.Background = NewBrush(bgHex);
            b.BorderBrush = NewBrush(borderHex);
            b.BorderThickness = new Thickness(1);
            b.CornerRadius = new CornerRadius(10);
            b.Padding = new Thickness(9, 2, 9, 2);
            b.VerticalAlignment = VerticalAlignment.Center;
            b.Margin = new Thickness(0, 0, 8, 0);

            TextBlock tb = new TextBlock();
            tb.Text = text;
            tb.Foreground = NewBrush(fgHex);
            tb.FontSize = 10.5;
            tb.FontWeight = FontWeights.Bold;
            b.Child = tb;
            return b;
        }

        private static Button NewStyledButton(string text, string styleKey)
        {
            Button btn = new Button();
            btn.Content = text;
            btn.Style = (Style)MainWindow.FindResource(styleKey);
            btn.Margin = new Thickness(6, 0, 0, 0);
            btn.VerticalAlignment = VerticalAlignment.Center;
            return btn;
        }

        private static Border NewCardShell(string borderHex, string bgHex)
        {
            Border bd = new Border();
            bd.Background = NewBrush(bgHex);
            bd.BorderBrush = NewBrush(borderHex);
            bd.BorderThickness = new Thickness(1);
            bd.CornerRadius = new CornerRadius(9);
            bd.Padding = new Thickness(14, 11, 14, 11);
            bd.Margin = new Thickness(0, 0, 0, 8);
            return bd;
        }

        private static void UpdateVaultBadge()
        {
            int tCnt = State.Tweaks.Values.Count(x => x.Applied);
            int aCnt = State.Apps.Values.Count(x => x.InstalledByTool);
            if (UI.ContainsKey("TxtVaultSummary"))
            {
                ((TextBlock)UI["TxtVaultSummary"]).Text = string.Format("{0} Tweaks | {1} Runtimes Tracked", tCnt, aCnt);
            }
        }

        private static void SwitchTab(string viewName)
        {
            string[,] pairs = new string[,] {
                { "NavAudit", "ViewAudit" },
                { "NavStatus", "ViewStatus" },
                { "NavDrivers", "ViewDrivers" },
                { "NavSoftware", "ViewSoftware" },
                { "NavTweaks", "ViewTweaks" },
                { "NavMaint", "ViewMaint" },
                { "NavReset", "ViewReset" }
            };

            for (int i = 0; i < pairs.GetLength(0); i++)
            {
                Button btn = (Button)UI[pairs[i, 0]];
                UIElement view = UI[pairs[i, 1]];
                if (pairs[i, 1] == viewName)
                {
                    view.Visibility = Visibility.Visible;
                    btn.Background = NewBrush("#17253D");
                    btn.BorderBrush = NewBrush("#3FA0ED");
                    btn.Foreground = NewBrush("#FFFFFF");
                }
                else
                {
                    view.Visibility = Visibility.Collapsed;
                    btn.Background = Brushes.Transparent;
                    btn.BorderBrush = Brushes.Transparent;
                    btn.Foreground = NewBrush("#CBD5E1");
                }
            }

            if (viewName == "ViewStatus") RenderStatusDashboard();
            if (viewName == "ViewReset") RenderRevertView();
        }

        private static void RenderManualScanWelcome()
        {
            StackPanel panel = (StackPanel)UI["AuditListPanel"];
            panel.Children.Clear();
            Border card = NewCardShell("#3FA0ED", "#0D172A");
            StackPanel sp = new StackPanel();
            TextBlock t1 = new TextBlock();
            t1.Text = "Manual Deep Scan Mode Active - ASARPCBoost (Ringer Studio v6.0 PRO)";
            t1.Foreground = NewBrush("#F8FAFC");
            t1.FontWeight = FontWeights.Bold;
            t1.FontSize = 14;
            TextBlock t2 = new TextBlock();
            t2.Text = "Automatic startup scanning is disabled so the app launches instantaneously. Click 'Start Scan' above to run the 9-stage A-to-Z Gaming Audit, click 'Stop Scan' to cancel cleanly at any point, or click 'Restart Scan' to run again from 0%.";
            t2.Foreground = NewBrush("#CBD5E1");
            t2.FontSize = 12.5;
            t2.TextWrapping = TextWrapping.Wrap;
            t2.Margin = new Thickness(0, 6, 0, 0);
            sp.Children.Add(t1);
            sp.Children.Add(t2);
            card.Child = sp;
            panel.Children.Add(card);
        }

        private static void UpdateFilterStyles(string activeKey)
        {
            Dictionary<string, Button> map = new Dictionary<string, Button> {
                { "ALL", (Button)UI["FltAll"] },
                { "ISSUES", (Button)UI["FltIssues"] },
                { "DRIVERS", (Button)UI["FltDrivers"] },
                { "TWEAKS", (Button)UI["FltTweaks"] },
                { "SOFTWARE", (Button)UI["FltSoftware"] }
            };
            foreach (KeyValuePair<string, Button> kv in map)
            {
                kv.Value.Style = (Style)MainWindow.FindResource(kv.Key == activeKey ? "PrimaryBtn" : "SecondaryBtn");
            }
        }

        private static void RenderAuditList(string filter)
        {
            CurrentFilter = filter;
            UpdateFilterStyles(filter);
            StackPanel panel = (StackPanel)UI["AuditListPanel"];
            panel.Children.Clear();

            foreach (AuditItem r in AuditResults)
            {
                if (filter == "ISSUES" && r.Status != "FAIL" && r.Status != "WARN") continue;
                if (filter == "DRIVERS" && r.Category != "Drivers") continue;
                if (filter == "TWEAKS" && r.Category != "Tweaks" && r.Category != "Windows Gaming") continue;
                if (filter == "SOFTWARE" && r.Category != "Core Runtimes") continue;

                Border card = NewCardShell("#1F2937", "#111827");
                Grid grid = new Grid();
                grid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
                grid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });

                Border pill;
                if (r.Status == "PASS") pill = NewPillBadge("PASS", "#052E16", "#4ADE80", "#166534");
                else if (r.Status == "WARN") pill = NewPillBadge("WARN", "#451A03", "#FBBF24", "#92400E");
                else if (r.Status == "FAIL") pill = NewPillBadge("FAIL", "#450A0A", "#F87171", "#991B1B");
                else pill = NewPillBadge("INFO", "#0C2D48", "#3FA0ED", "#1E40AF");
                Grid.SetColumn(pill, 0);

                StackPanel sp = new StackPanel();
                TextBlock hdr = new TextBlock { Text = string.Format("[{0}]  {1}", r.Category, r.Check), Foreground = NewBrush("#F8FAFC"), FontWeight = FontWeights.SemiBold, FontSize = 13 };
                TextBlock val = new TextBlock { Text = r.Value, Foreground = NewBrush("#3FA0ED"), FontFamily = new FontFamily("Consolas"), FontSize = 12, Margin = new Thickness(0, 2, 0, 0), TextWrapping = TextWrapping.Wrap };
                TextBlock adv = new TextBlock { Text = r.Advice, Foreground = NewBrush("#94A3B8"), FontSize = 11.5, TextWrapping = TextWrapping.Wrap, Margin = new Thickness(0, 2, 0, 0) };
                sp.Children.Add(hdr); sp.Children.Add(val); sp.Children.Add(adv);
                Grid.SetColumn(sp, 1);

                grid.Children.Add(pill);
                grid.Children.Add(sp);
                card.Child = grid;
                panel.Children.Add(card);
            }
        }

        private static void RenderStatusDashboard()
        {
            StackPanel panel = (StackPanel)UI["StatusListPanel"];
            panel.Children.Clear();
            List<string> installedNames = GetInstalledSoftwareNames();

            panel.Children.Add(new TextBlock {
                Text = string.Format("GAMING & OS ENGINEERING TWEAKS ({0})", OSInfo.Family),
                Foreground = NewBrush("#3FA0ED"), FontWeight = FontWeights.Bold, FontSize = 12, Margin = new Thickness(0, 0, 0, 8)
            });

            foreach (TweakDef tw in TweakCatalog)
            {
                Border card = NewCardShell("#1F2937", "#111827");
                DockPanel dp = new DockPanel();
                Border pill;
                if (!TestOSCompatible(tw.SupportedOS, tw.MinBuild)) pill = NewPillBadge("OS-BLOCKED", "#1E293B", "#94A3B8", "#334155");
                else if (State.Tweaks.ContainsKey(tw.Id) && State.Tweaks[tw.Id].Applied) pill = NewPillBadge("APPLIED BY STUDIO (REVERSIBLE)", "#052E16", "#4ADE80", "#166534");
                else if (TestTweakActive(tw)) pill = NewPillBadge("ALREADY OPTIMAL", "#0C2D48", "#3FA0ED", "#1E40AF");
                else pill = NewPillBadge("NOT APPLIED", "#451A03", "#FBBF24", "#92400E");

                DockPanel.SetDock(pill, Dock.Right);
                dp.Children.Add(pill);
                dp.Children.Add(new TextBlock {
                    Text = string.Format("{0}  [{1}]", tw.Name, tw.Category),
                    Foreground = NewBrush("#F8FAFC"), FontSize = 12.5, FontWeight = FontWeights.SemiBold, VerticalAlignment = VerticalAlignment.Center
                });
                card.Child = dp;
                panel.Children.Add(card);
            }

            panel.Children.Add(new TextBlock {
                Text = "CORE GAMING RUNTIMES (ZERO BLOAT)",
                Foreground = NewBrush("#C084FC"), FontWeight = FontWeights.Bold, FontSize = 12, Margin = new Thickness(0, 14, 0, 8)
            });

            foreach (SoftwareDef sw in SoftwareCatalog)
            {
                Border card = NewCardShell("#1F2937", "#111827");
                DockPanel dp = new DockPanel();
                Border pill;
                if (!TestOSCompatible(sw.SupportedOS, 0)) pill = NewPillBadge("OS-BLOCKED", "#1E293B", "#94A3B8", "#334155");
                else if (State.Apps.ContainsKey(sw.Id) && State.Apps[sw.Id].InstalledByTool) pill = NewPillBadge("INSTALLED BY STUDIO", "#052E16", "#4ADE80", "#166534");
                else if (TestSoftwareInstalled(sw, installedNames)) pill = NewPillBadge("INSTALLED & VERIFIED", "#0C2D48", "#3FA0ED", "#1E40AF");
                else pill = NewPillBadge("NOT INSTALLED", "#451A03", "#FBBF24", "#92400E");

                DockPanel.SetDock(pill, Dock.Right);
                dp.Children.Add(pill);
                dp.Children.Add(new TextBlock {
                    Text = string.Format("{0}  [{1}]", sw.Name, sw.Category),
                    Foreground = NewBrush("#F8FAFC"), FontSize = 12.5, FontWeight = FontWeights.SemiBold, VerticalAlignment = VerticalAlignment.Center
                });
                card.Child = dp;
                panel.Children.Add(card);
            }
        }

        private static void RenderDriversView()
        {
            StackPanel panel = (StackPanel)UI["DriverListPanel"];
            panel.Children.Clear();

            if (ProblemDrivers.Count == 0)
            {
                Border card = NewCardShell("#166534", "#052E16");
                card.Child = new TextBlock {
                    Text = "Device Manager Deep Scan Clean: 0 missing or errored hardware drivers detected. Click '1-Click Official WHQL Driver Scan & Install' above to check for optional Microsoft-signed driver updates.",
                    Foreground = NewBrush("#4ADE80"), FontSize = 13, TextWrapping = TextWrapping.Wrap
                };
                panel.Children.Add(card);
            }
            else
            {
                foreach (ProblemDriver drvItem in ProblemDrivers)
                {
                    ProblemDriver d = drvItem;
                    Border card = NewCardShell("#991B1B", "#16121A");
                    Grid grid = new Grid();
                    grid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
                    grid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

                    StackPanel sp = new StackPanel();
                    sp.Children.Add(new TextBlock {
                        Text = string.Format("{0}  (Error Code {1}: {2})", d.Name, d.ErrorCode, d.ErrorText),
                        Foreground = NewBrush("#F87171"), FontWeight = FontWeights.Bold, FontSize = 13.5
                    });
                    sp.Children.Add(new TextBlock {
                        Text = string.Format("Hardware ID: {0}  |  Detected Vendor: {1}", d.HardwareId, d.Vendor),
                        Foreground = NewBrush("#CBD5E1"), FontFamily = new FontFamily("Consolas"), FontSize = 11.5, Margin = new Thickness(0, 4, 0, 0)
                    });
                    Grid.SetColumn(sp, 0);

                    StackPanel btns = new StackPanel { Orientation = Orientation.Horizontal, VerticalAlignment = VerticalAlignment.Center };
                    Button btnCat = NewStyledButton("MS Catalog Link", "PrimaryBtn");
                    btnCat.Click += delegate
                    {
                        if (ShowPermissionDialog("Open Microsoft Update Catalog", string.Format("Device: {0}\nExact Hardware ID Search URL:\n{1}", d.Name, d.CatalogUrl), "Read-only official Microsoft website"))
                        {
                            WriteAppLog("Opening MS Catalog: " + d.CatalogUrl, "LINK");
                            if (!DummyMode) OpenShellTarget(d.CatalogUrl);
                        }
                    };
                    Button btnVen = NewStyledButton(d.Vendor + " Portal", "PurpleBtn");
                    btnVen.Click += delegate
                    {
                        if (ShowPermissionDialog("Open Official Vendor Portal", string.Format("Vendor: {0}\nURL:\n{1}", d.Vendor, d.VendorUrl), "Read-only official vendor website"))
                        {
                            WriteAppLog("Opening Vendor Portal: " + d.VendorUrl, "LINK");
                            if (!DummyMode) OpenShellTarget(d.VendorUrl);
                        }
                    };
                    btns.Children.Add(btnCat); btns.Children.Add(btnVen);
                    Grid.SetColumn(btns, 1);

                    grid.Children.Add(sp); grid.Children.Add(btns);
                    card.Child = grid;
                    panel.Children.Add(card);
                }
            }

            Border portalCard = NewCardShell("#1E293B", "#111827");
            StackPanel psp = new StackPanel();
            psp.Children.Add(new TextBlock {
                Text = "OFFICIAL VERIFIED DRIVER PORTALS (ZERO THIRD-PARTY DRIVER BOOSTERS)",
                Foreground = NewBrush("#94A3B8"), FontSize = 11, FontWeight = FontWeights.Bold, Margin = new Thickness(0, 0, 0, 8)
            });

            WrapPanel row = new WrapPanel();
            string[,] portals = new string[,] {
                { "NVIDIA Drivers", "https://www.nvidia.com/en-in/drivers/" },
                { "AMD Drivers", "https://www.amd.com/en/support/download/drivers.html" },
                { "Intel Drivers", "https://www.intel.com/content/www/us/en/download-center/home.html" },
                { "Realtek Audio/LAN", "https://www.realtek.com/Download/Index?cate_id=193" },
                { "ASUS Support", "https://www.asus.com/support/download-center/" },
                { "MSI Support", "https://www.msi.com/support/download" },
                { "Gigabyte Support", "https://www.gigabyte.com/Support" }
            };
            for (int i = 0; i < portals.GetLength(0); i++)
            {
                string pName = portals[i, 0];
                string pUrl = portals[i, 1];
                Button b = NewStyledButton(pName, "SecondaryBtn");
                b.Margin = new Thickness(0, 0, 8, 6);
                b.Click += delegate
                {
                    if (ShowPermissionDialog("Open " + pName, "Official URL:\n" + pUrl, "Read-only official vendor website"))
                    {
                        WriteAppLog("Opening " + pUrl, "LINK");
                        if (!DummyMode) OpenShellTarget(pUrl);
                    }
                };
                row.Children.Add(b);
            }
            psp.Children.Add(row);
            portalCard.Child = psp;
            panel.Children.Add(portalCard);
        }

        private static void RenderSoftwareView()
        {
            StackPanel panel = (StackPanel)UI["SoftwareListPanel"];
            panel.Children.Clear();
            List<string> installedNames = GetInstalledSoftwareNames();

            foreach (SoftwareDef swItem in SoftwareCatalog)
            {
                SoftwareDef sw = swItem;
                bool compat = TestOSCompatible(sw.SupportedOS, 0);
                bool isInst = compat && TestSoftwareInstalled(sw, installedNames);
                bool byTool = State.Apps.ContainsKey(sw.Id) && State.Apps[sw.Id].InstalledByTool;

                Border card = NewCardShell("#1F2937", "#111827");
                Grid grid = new Grid();
                grid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
                grid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

                StackPanel sp = new StackPanel();
                StackPanel topRow = new StackPanel { Orientation = Orientation.Horizontal };
                Border pill;
                if (!compat) pill = NewPillBadge("NOT FOR " + OSInfo.Family, "#1E293B", "#94A3B8", "#334155");
                else if (byTool) pill = NewPillBadge("INSTALLED BY STUDIO", "#052E16", "#4ADE80", "#166534");
                else if (isInst) pill = NewPillBadge("INSTALLED & VERIFIED", "#0C2D48", "#3FA0ED", "#1E40AF");
                else pill = NewPillBadge("NOT INSTALLED", "#451A03", "#FBBF24", "#92400E");

                topRow.Children.Add(pill);
                topRow.Children.Add(new TextBlock { Text = sw.Name, Foreground = NewBrush("#F8FAFC"), FontWeight = FontWeights.SemiBold, FontSize = 13, VerticalAlignment = VerticalAlignment.Center });
                sp.Children.Add(topRow);
                sp.Children.Add(new TextBlock { Text = string.Format("[{0}] {1}", sw.Category, sw.Desc), Foreground = NewBrush("#94A3B8"), FontSize = 11.5, TextWrapping = TextWrapping.Wrap, Margin = new Thickness(0, 4, 0, 0) });
                Grid.SetColumn(sp, 0);

                StackPanel btns = new StackPanel { Orientation = Orientation.Horizontal, VerticalAlignment = VerticalAlignment.Center };
                if (compat)
                {
                    if (!isInst)
                    {
                        Button bInst = NewStyledButton("1-Click Install", "PrimaryBtn");
                        bInst.Click += delegate { InvokeInstallSoftware(sw); };
                        btns.Children.Add(bInst);
                    }
                    else
                    {
                        Button bUn = NewStyledButton("Uninstall", "DangerBtn");
                        bUn.Click += delegate { InvokeUninstallSoftware(sw, false); };
                        btns.Children.Add(bUn);
                    }
                    Button bLink = NewStyledButton("Direct Link", "SecondaryBtn");
                    bLink.Click += delegate
                    {
                        string u = (OSInfo.Family == "Win7" || OSInfo.Family == "Win8" || OSInfo.Family == "Win81") ? sw.UrlLegacy : sw.UrlWin1011;
                        if (ShowPermissionDialog("Open Official Download Link", string.Format("Runtime: {0}\nURL:\n{1}", sw.Name, u), "Read-only official Microsoft download link"))
                        {
                            WriteAppLog("Opening official link: " + u, "LINK");
                            if (!DummyMode) OpenShellTarget(u);
                        }
                    };
                    btns.Children.Add(bLink);
                }
                Grid.SetColumn(btns, 1);

                grid.Children.Add(sp); grid.Children.Add(btns);
                card.Child = grid;
                panel.Children.Add(card);
            }
        }

        private static void RenderTweaksView()
        {
            StackPanel panel = (StackPanel)UI["TweaksListPanel"];
            panel.Children.Clear();

            foreach (TweakDef twItem in TweakCatalog)
            {
                TweakDef tw = twItem;
                bool compat = TestOSCompatible(tw.SupportedOS, tw.MinBuild);
                bool active = compat && TestTweakActive(tw);
                bool byTool = State.Tweaks.ContainsKey(tw.Id) && State.Tweaks[tw.Id].Applied;

                Border card = NewCardShell("#1F2937", "#111827");
                Grid grid = new Grid();
                grid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
                grid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

                StackPanel sp = new StackPanel();
                StackPanel topRow = new StackPanel { Orientation = Orientation.Horizontal };
                Border pill;
                if (!compat) pill = NewPillBadge("BLOCKED (" + OSInfo.Family + ")", "#1E293B", "#94A3B8", "#334155");
                else if (byTool) pill = NewPillBadge("APPLIED (BACKUP SAVED)", "#052E16", "#4ADE80", "#166534");
                else if (active) pill = NewPillBadge("ALREADY OPTIMAL", "#0C2D48", "#3FA0ED", "#1E40AF");
                else pill = NewPillBadge("NOT APPLIED", "#451A03", "#FBBF24", "#92400E");

                topRow.Children.Add(pill);
                topRow.Children.Add(new TextBlock { Text = tw.Name, Foreground = NewBrush("#F8FAFC"), FontWeight = FontWeights.SemiBold, FontSize = 13, VerticalAlignment = VerticalAlignment.Center });
                sp.Children.Add(topRow);
                sp.Children.Add(new TextBlock { Text = string.Format("[{0}] {1}", tw.Category, tw.Desc), Foreground = NewBrush("#94A3B8"), FontSize = 11.5, TextWrapping = TextWrapping.Wrap, Margin = new Thickness(0, 4, 0, 0) });
                Grid.SetColumn(sp, 0);

                StackPanel btns = new StackPanel { Orientation = Orientation.Horizontal, VerticalAlignment = VerticalAlignment.Center };
                if (compat)
                {
                    if (!active)
                    {
                        Button bApp = NewStyledButton("Apply Tweak", "GreenBtn");
                        bApp.Click += delegate { InvokeApplyTweak(tw); };
                        btns.Children.Add(bApp);
                    }
                    if (byTool)
                    {
                        Button bRev = NewStyledButton("Revert Default", "WarnBtn");
                        bRev.Click += delegate { InvokeRevertTweak(tw, false); };
                        btns.Children.Add(bRev);
                    }
                }
                Grid.SetColumn(btns, 1);

                grid.Children.Add(sp); grid.Children.Add(btns);
                card.Child = grid;
                panel.Children.Add(card);
            }
        }

        private static void RenderMaintView()
        {
            StackPanel panel = (StackPanel)UI["MaintListPanel"];
            panel.Children.Clear();

            MaintToolDef[] tools = new MaintToolDef[] {
                new MaintToolDef { Id="M1", BtnStyle="PrimaryBtn", BtnTxt="Flush DNS", Name="Flush DNS Resolver Cache (ipconfig /flushdns)", Desc="Clears stale DNS records for fresh routing and faster game server lookups.", Action="FlushDns" },
                new MaintToolDef { Id="M2", BtnStyle="WarnBtn", BtnTxt="Full Net Reset", Name="Full Network Stack Reset (Winsock + TCP/IP + DHCP Renew)", Desc="Runs DNS flush, Winsock reset, TCP/IP reset, and DHCP release/renew to fix ping spikes and LAN glitches.", Action="NetReset" },
                new MaintToolDef { Id="M3", BtnStyle="PurpleBtn", BtnTxt="Reset Graphics", Name="Live Graphics Driver Reset (Official Win + Ctrl + Shift + B)", Desc="Triggers Windows' safe 1-second display driver restart (brief beep and screen blink) to fix flickering or stuck clocks.", Action="GpuReset" },
                new MaintToolDef { Id="M4", BtnStyle="GreenBtn", BtnTxt="Clean Caches", Name="Clean Temp, DirectX & NVIDIA Shader Cache", Desc="Safely clears %TEMP%, Windows Temp, D3DSCache, and NVIDIA DXCache/GLCache to reduce shader stutter and reclaim disk space.", Action="CleanTemp" },
                new MaintToolDef { Id="M5", BtnStyle="SecondaryBtn", BtnTxt="Restart Explorer", Name="Restart Windows Explorer (Taskbar / UI Glitch Fix)", Desc="Cleanly restarts explorer.exe to resolve frozen taskbar or desktop UI glitches without rebooting.", Action="RestartExplorer" },
                new MaintToolDef { Id="M6", BtnStyle="SecondaryBtn", BtnTxt="Check Health", Name="DISM System Image CheckHealth (100% Read-Only)", Desc="Checks Windows component store integrity without modifying system files.", Action="DismCheck" },
                new MaintToolDef { Id="M7", BtnStyle="SecondaryBtn", BtnTxt="Run SFC Scan", Name="System File Checker (sfc /scannow - Elevated Window)", Desc="Scans and repairs corrupted Windows system files using the official local Windows cache.", Action="SfcScan" },
                new MaintToolDef { Id="M8", BtnStyle="SecondaryBtn", BtnTxt="Inspect RAM", Name="Show Top 10 RAM Consuming Processes in Live Log", Desc="Prints the top 10 highest-memory running processes in the Live Activity Log drawer below.", Action="TopRam" },
                new MaintToolDef { Id="M9", BtnStyle="DangerBtn", BtnTxt="Restart PC", Name="Restart PC (Clean Reboot After Tweaks / Driver Install)", Desc="Triggers a clean 5-second confirmed Windows restart after applying HAGS, MPO, Network Reset, or drivers.", Action="RestartPC" }
            };

            foreach (MaintToolDef mItem in tools)
            {
                MaintToolDef m = mItem;
                Border card = NewCardShell("#1F2937", "#111827");
                Grid grid = new Grid();
                grid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
                grid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

                StackPanel sp = new StackPanel();
                sp.Children.Add(new TextBlock { Text = m.Name, Foreground = NewBrush("#F8FAFC"), FontWeight = FontWeights.SemiBold, FontSize = 13 });
                sp.Children.Add(new TextBlock { Text = m.Desc, Foreground = NewBrush("#94A3B8"), FontSize = 11.5, TextWrapping = TextWrapping.Wrap, Margin = new Thickness(0, 3, 0, 0) });
                Grid.SetColumn(sp, 0);

                Button btn = NewStyledButton(m.BtnTxt, m.BtnStyle);
                btn.Click += delegate { InvokeMaintAction(m); };
                Grid.SetColumn(btn, 1);

                grid.Children.Add(sp); grid.Children.Add(btn);
                card.Child = grid;
                panel.Children.Add(card);
            }

            Border qCard = NewCardShell("#1E293B", "#111827");
            StackPanel qsp = new StackPanel();
            qsp.Children.Add(new TextBlock {
                Text = "QUICK WINDOWS ENGINEER SHORTCUTS",
                Foreground = NewBrush("#3FA0ED"), FontSize = 11, FontWeight = FontWeights.Bold, Margin = new Thickness(0, 0, 0, 8)
            });

            WrapPanel row = new WrapPanel();
            string[,] shortcuts = new string[,] {
                { "Event Viewer", "eventvwr.msc" },
                { "Device Manager", "devmgmt.msc" },
                { "Network Adapters", "ncpa.cpl" },
                { "Power Options", "powercfg.cpl" },
                { "DirectX Diag (dxdiag)", "dxdiag.exe" },
                { "System Restore UI", "rstrui.exe" }
            };
            for (int i = 0; i < shortcuts.GetLength(0); i++)
            {
                string scName = shortcuts[i, 0];
                string scCmd = shortcuts[i, 1];
                Button b = NewStyledButton(scName, "SecondaryBtn");
                b.Margin = new Thickness(0, 0, 8, 6);
                b.Click += delegate
                {
                    if (!DummyMode) OpenShellTarget(scCmd);
                    WriteAppLog(string.Format("Launched Windows tool: {0} ({1})", scName, scCmd), "INFO");
                };
                row.Children.Add(b);
            }
            qsp.Children.Add(row);
            qCard.Child = qsp;
            panel.Children.Add(qCard);
        }

        private static void RenderRevertView()
        {
            StackPanel panel = (StackPanel)UI["RevertListPanel"];
            panel.Children.Clear();

            Border vInfo = NewCardShell("#1E40AF", "#0D172A");
            vInfo.Child = new TextBlock {
                Text = string.Format("Permanent Vault Files (Survives Reboots & Shutdowns):\nPrimary      : {0}\nMirror       : {1}\n.reg Backups : {2}", StateFile, MirrorFile, RegBackupDir),
                Foreground = NewBrush("#93C5FD"), FontFamily = new FontFamily("Consolas"), FontSize = 11, TextWrapping = TextWrapping.Wrap
            };
            panel.Children.Add(vInfo);

            bool foundAny = false;
            foreach (TweakDef twItem in TweakCatalog)
            {
                TweakDef tw = twItem;
                if (State.Tweaks.ContainsKey(tw.Id) && State.Tweaks[tw.Id].Applied)
                {
                    foundAny = true;
                    TweakBackup rec = State.Tweaks[tw.Id];
                    string origSummary = rec.ExistedOriginally
                        ? ("Original Pre-Tool Value: " + (rec.OriginalValue ?? ""))
                        : "Original State: Not Present (Will be cleanly removed on revert)";

                    Border card = NewCardShell("#92400E", "#14141D");
                    Grid grid = new Grid();
                    grid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
                    grid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

                    StackPanel sp = new StackPanel();
                    sp.Children.Add(new TextBlock { Text = "[TWEAK] " + tw.Name, Foreground = NewBrush("#FBBF24"), FontWeight = FontWeights.Bold, FontSize = 13 });
                    sp.Children.Add(new TextBlock { Text = string.Format("Applied: {0}  |  {1}", rec.AppliedAt, origSummary), Foreground = NewBrush("#CBD5E1"), FontSize = 11.5, Margin = new Thickness(0, 3, 0, 0) });
                    Grid.SetColumn(sp, 0);

                    Button btn = NewStyledButton("Revert to Default", "WarnBtn");
                    btn.Click += delegate { InvokeRevertTweak(tw, false); };
                    Grid.SetColumn(btn, 1);

                    grid.Children.Add(sp); grid.Children.Add(btn);
                    card.Child = grid;
                    panel.Children.Add(card);
                }
            }

            foreach (SoftwareDef swItem in SoftwareCatalog)
            {
                SoftwareDef sw = swItem;
                if (State.Apps.ContainsKey(sw.Id) && State.Apps[sw.Id].InstalledByTool)
                {
                    foundAny = true;
                    AppBackup rec = State.Apps[sw.Id];
                    Border card = NewCardShell("#1E40AF", "#111827");
                    Grid grid = new Grid();
                    grid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
                    grid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });

                    StackPanel sp = new StackPanel();
                    sp.Children.Add(new TextBlock { Text = "[RUNTIME] " + sw.Name, Foreground = NewBrush("#3FA0ED"), FontWeight = FontWeights.Bold, FontSize = 13 });
                    sp.Children.Add(new TextBlock { Text = string.Format("Installed by Studio on {0} via {1}", rec.InstalledAt, rec.Method), Foreground = NewBrush("#CBD5E1"), FontSize = 11.5, Margin = new Thickness(0, 3, 0, 0) });
                    Grid.SetColumn(sp, 0);

                    Button btn = NewStyledButton("Uninstall Runtime", "DangerBtn");
                    btn.Click += delegate { InvokeUninstallSoftware(sw, false); };
                    Grid.SetColumn(btn, 1);

                    grid.Children.Add(sp); grid.Children.Add(btn);
                    card.Child = grid;
                    panel.Children.Add(card);
                }
            }

            if (!foundAny)
            {
                Border empty = NewCardShell("#1F2937", "#111827");
                empty.Child = new TextBlock {
                    Text = "Vault Clean: No tweaks have been applied or runtimes installed by ASARPCBoost yet. Whenever you apply a change, its exact original pre-tool state is permanently backed up here for 1-click rollback.",
                    Foreground = NewBrush("#94A3B8"), FontSize = 12.5, TextWrapping = TextWrapping.Wrap
                };
                panel.Children.Add(empty);
            }
        }

        private static void RenderAllDynamicViews()
        {
            UpdateVaultBadge();
            UpdateRestorePointBanner();
            RenderStatusDashboard();
            RenderDriversView();
            RenderSoftwareView();
            RenderTweaksView();
            RenderMaintView();
            RenderRevertView();
        }

        // ----------------------------------------------------------------------
        // ACTION ENGINE (APPLY, REVERT, INSTALL, WHQL DRIVERS, MAINTENANCE)
        // ----------------------------------------------------------------------
        private static void InvokeApplyTweak(TweakDef tw)
        {
            if (!TestOSCompatible(tw.SupportedOS, tw.MinBuild))
            {
                WriteAppLog(string.Format("OS-Guard blocked {0} on {1}.", tw.Name, OSInfo.Family), "BLOCK");
                return;
            }
            if (!AssertRestorePointReady("Apply Tweak: " + tw.Name)) return;
            if (!ShowPermissionDialog("Apply Tweak: " + tw.Name,
                string.Format("{0}\n\nOS Verified: {1} ({2})", tw.Desc, OSInfo.Family, OSInfo.Arch), null)) return;

            bool alreadyBackedUp = State.Tweaks.ContainsKey(tw.Id);
            TweakBackup bk = alreadyBackedUp ? State.Tweaks[tw.Id] : new TweakBackup();

            if (!alreadyBackedUp)
            {
                switch (tw.Type)
                {
                    case "UltimatePower":
                    {
                        string pg, pn;
                        GetActivePowerSchemeInfo(out pg, out pn);
                        bk.ExistedOriginally = true;
                        bk.OriginalValue = pg;
                        bk.OriginalType = "PowerPlanGuid";
                        bk.ExtraNote = pn;
                        break;
                    }
                    case "RegSingle":
                    {
                        ExportRegKeySnapshot(tw.RegHive, tw.RegSubKey, tw.Id);
                        bk.ExistedOriginally = TestRegValueExists(tw.RegHive, tw.RegSubKey, tw.RegName);
                        if (bk.ExistedOriginally)
                        {
                            object ov = GetRegValue(tw.RegHive, tw.RegSubKey, tw.RegName);
                            bk.OriginalValue = ov != null ? ov.ToString() : "";
                        }
                        bk.OriginalType = tw.RegType;
                        break;
                    }
                    case "RegMulti":
                    {
                        ExportRegKeySnapshot(tw.RegHive, tw.RegSubKey, tw.Id);
                        bk.ExtraBackup = new List<RegKeyBackup>();
                        foreach (RegKeySpec k in tw.Keys)
                        {
                            bool ex = TestRegValueExists(tw.RegHive, tw.RegSubKey, k.Name);
                            object ov = ex ? GetRegValue(tw.RegHive, tw.RegSubKey, k.Name) : null;
                            bk.ExtraBackup.Add(new RegKeyBackup {
                                Hive = tw.RegHive, SubKey = tw.RegSubKey, Name = k.Name,
                                Existed = ex, Value = ov != null ? ov.ToString() : "", RegType = k.RegType
                            });
                        }
                        if (tw.ExtraReg != null)
                        {
                            ExportRegKeySnapshot(tw.ExtraReg.Hive, tw.ExtraReg.SubKey, tw.Id + "_Extra");
                            bool ex2 = TestRegValueExists(tw.ExtraReg.Hive, tw.ExtraReg.SubKey, tw.ExtraReg.Name);
                            object ov2 = ex2 ? GetRegValue(tw.ExtraReg.Hive, tw.ExtraReg.SubKey, tw.ExtraReg.Name) : null;
                            bk.ExtraBackup.Add(new RegKeyBackup {
                                Hive = tw.ExtraReg.Hive, SubKey = tw.ExtraReg.SubKey, Name = tw.ExtraReg.Name,
                                Existed = ex2, Value = ov2 != null ? ov2.ToString() : "", RegType = tw.ExtraReg.RegType
                            });
                        }
                        bk.ExistedOriginally = true;
                        bk.OriginalValue = string.Format("MultiKey ({0} keys)", bk.ExtraBackup.Count);
                        bk.OriginalType = "RegMulti";
                        break;
                    }
                    case "WindowedOpt":
                    {
                        ExportRegKeySnapshot(tw.RegHive, tw.RegSubKey, tw.Id);
                        bk.ExistedOriginally = TestRegValueExists(tw.RegHive, tw.RegSubKey, tw.RegName);
                        if (bk.ExistedOriginally)
                        {
                            object ov = GetRegValue(tw.RegHive, tw.RegSubKey, tw.RegName);
                            bk.OriginalValue = ov != null ? ov.ToString() : "";
                        }
                        bk.OriginalType = "String";
                        break;
                    }
                    case "PowerCfg":
                    {
                        int? ov = GetPowerCfgAcValue(tw.SubGroup, tw.Setting);
                        bk.ExistedOriginally = ov.HasValue;
                        bk.OriginalValue = ov.HasValue ? ov.Value.ToString() : "";
                        bk.OriginalType = "PowerCfg";
                        break;
                    }
                    case "BcdHpet":
                    {
                        string bcd = RunCommandCapture("bcdedit.exe", "/enum {current}", 6000);
                        bk.ExistedOriginally = Regex.IsMatch(bcd, @"useplatformclock\s+Yes", RegexOptions.IgnoreCase);
                        bk.OriginalValue = bk.ExistedOriginally ? "Yes" : "Default";
                        bk.OriginalType = "BcdHpet";
                        break;
                    }
                    case "Hibernate":
                    {
                        string sysDrive = Environment.GetEnvironmentVariable("SystemDrive") ?? "C:";
                        bk.OriginalValue = File.Exists(sysDrive + @"\hiberfil.sys") ? "ON" : "OFF";
                        bk.ExistedOriginally = true;
                        bk.OriginalType = "Hibernate";
                        break;
                    }
                }
            }

            if (!DummyMode)
            {
                try
                {
                    switch (tw.Type)
                    {
                        case "UltimatePower":
                        {
                            string allPlans = RunCommandCapture("powercfg.exe", "/list", 6000);
                            string ultGuid = "";
                            foreach (string ln in allPlans.Split('\n'))
                            {
                                if (ln.IndexOf("Ultimate Performance", StringComparison.OrdinalIgnoreCase) >= 0)
                                {
                                    Match m = Regex.Match(ln, @"([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})");
                                    if (m.Success) { ultGuid = m.Groups[1].Value; break; }
                                }
                            }
                            if (string.IsNullOrEmpty(ultGuid))
                            {
                                string dup = RunCommandCapture("powercfg.exe", "-duplicatescheme e9a42b02-d5df-448d-aa00-03f14749eb61", 6000);
                                Match m = Regex.Match(dup, @"([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})");
                                if (m.Success) ultGuid = m.Groups[1].Value;
                            }
                            if (!string.IsNullOrEmpty(ultGuid)) RunCommandCapture("powercfg.exe", "/setactive " + ultGuid, 6000);
                            else RunCommandCapture("powercfg.exe", "/setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c", 6000);
                            break;
                        }
                        case "RegSingle":
                        {
                            SetRegValue(tw.RegHive, tw.RegSubKey, tw.RegName, tw.TargetValue, tw.RegType, tw.IsHexMaxDword);
                            break;
                        }
                        case "RegMulti":
                        {
                            foreach (RegKeySpec k in tw.Keys)
                            {
                                SetRegValue(tw.RegHive, tw.RegSubKey, k.Name, k.Value, k.RegType, false);
                            }
                            if (tw.ExtraReg != null)
                            {
                                SetRegValue(tw.ExtraReg.Hive, tw.ExtraReg.SubKey, tw.ExtraReg.Name, tw.ExtraReg.Value, tw.ExtraReg.RegType, false);
                            }
                            break;
                        }
                        case "WindowedOpt":
                        {
                            object curObj = GetRegValue(tw.RegHive, tw.RegSubKey, tw.RegName);
                            string curS = curObj != null ? curObj.ToString() : "";
                            string newS;
                            if (curS.IndexOf("SwapEffectUpgradeEnable=0", StringComparison.OrdinalIgnoreCase) >= 0)
                                newS = Regex.Replace(curS, "SwapEffectUpgradeEnable=0", "SwapEffectUpgradeEnable=1", RegexOptions.IgnoreCase);
                            else if (string.IsNullOrWhiteSpace(curS))
                                newS = "SwapEffectUpgradeEnable=1;";
                            else
                                newS = curS;
                            SetRegValue(tw.RegHive, tw.RegSubKey, tw.RegName, newS, "String", false);
                            break;
                        }
                        case "PowerCfg":
                        {
                            RunCommandCapture("powercfg.exe", string.Format("/setacvalueindex SCHEME_CURRENT {0} {1} {2}", tw.SubGroup, tw.Setting, tw.PowerTarget), 6000);
                            RunCommandCapture("powercfg.exe", "/setactive SCHEME_CURRENT", 6000);
                            break;
                        }
                        case "BcdHpet":
                        {
                            RunCommandCapture("bcdedit.exe", "/deletevalue useplatformclock", 6000);
                            break;
                        }
                        case "Hibernate":
                        {
                            RunCommandCapture("powercfg.exe", "/h off", 6000);
                            break;
                        }
                    }
                }
                catch (Exception ex)
                {
                    WriteAppLog(string.Format("Failed to apply {0}: {1}", tw.Name, ex.Message), "ERROR");
                    return;
                }
            }

            bk.Applied = true;
            bk.AppliedAt = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss");
            State.Tweaks[tw.Id] = bk;
            SaveSuiteState();
            WriteAppLog("Applied: " + tw.Name + " | Permanent Backup saved to Dual-Vault.", "SUCCESS");
            RenderAllDynamicViews();
        }

        private static void InvokeRevertTweak(TweakDef tw, bool skipPrompt)
        {
            if (!State.Tweaks.ContainsKey(tw.Id)) return;
            TweakBackup rec = State.Tweaks[tw.Id];
            if (!rec.Applied) return;

            if (!skipPrompt)
            {
                if (!AssertRestorePointReady("Revert Tweak: " + tw.Name)) return;
                if (!ShowPermissionDialog("Revert Tweak: " + tw.Name,
                    string.Format("Your exact original pre-tool value (saved on {0}) will be restored.", rec.AppliedAt),
                    "Reversible: Yes (You can re-apply anytime)")) return;
            }

            if (!DummyMode)
            {
                try
                {
                    switch (tw.Type)
                    {
                        case "UltimatePower":
                        {
                            if (!string.IsNullOrEmpty(rec.OriginalValue)) RunCommandCapture("powercfg.exe", "/setactive " + rec.OriginalValue, 6000);
                            break;
                        }
                        case "RegSingle":
                        {
                            if (rec.ExistedOriginally) SetRegValue(tw.RegHive, tw.RegSubKey, tw.RegName, rec.OriginalValue, tw.RegType, false);
                            else DeleteRegValue(tw.RegHive, tw.RegSubKey, tw.RegName);
                            break;
                        }
                        case "RegMulti":
                        {
                            if (rec.ExtraBackup != null)
                            {
                                foreach (RegKeyBackup b in rec.ExtraBackup)
                                {
                                    if (b.Existed) SetRegValue(b.Hive, b.SubKey, b.Name, b.Value, b.RegType, false);
                                    else DeleteRegValue(b.Hive, b.SubKey, b.Name);
                                }
                            }
                            break;
                        }
                        case "WindowedOpt":
                        {
                            if (rec.ExistedOriginally) SetRegValue(tw.RegHive, tw.RegSubKey, tw.RegName, rec.OriginalValue, "String", false);
                            else DeleteRegValue(tw.RegHive, tw.RegSubKey, tw.RegName);
                            break;
                        }
                        case "PowerCfg":
                        {
                            if (rec.ExistedOriginally && !string.IsNullOrEmpty(rec.OriginalValue))
                            {
                                RunCommandCapture("powercfg.exe", string.Format("/setacvalueindex SCHEME_CURRENT {0} {1} {2}", tw.SubGroup, tw.Setting, rec.OriginalValue), 6000);
                                RunCommandCapture("powercfg.exe", "/setactive SCHEME_CURRENT", 6000);
                            }
                            break;
                        }
                        case "BcdHpet":
                        {
                            if (rec.OriginalValue == "Yes") RunCommandCapture("bcdedit.exe", "/set useplatformclock true", 6000);
                            break;
                        }
                        case "Hibernate":
                        {
                            if (rec.OriginalValue == "ON") RunCommandCapture("powercfg.exe", "/h on", 6000);
                            break;
                        }
                    }
                }
                catch (Exception ex)
                {
                    WriteAppLog(string.Format("Revert error ({0}): {1}", tw.Name, ex.Message), "ERROR");
                    return;
                }
            }

            rec.Applied = false;
            SaveSuiteState();
            WriteAppLog("Reverted to exact original default: " + tw.Name, "REVERT");
            RenderAllDynamicViews();
        }

        private static void InvokeInstallSoftware(SoftwareDef sw)
        {
            if (!TestOSCompatible(sw.SupportedOS, 0))
            {
                WriteAppLog(string.Format("OS-Guard blocked {0} on {1}.", sw.Name, OSInfo.Family), "BLOCK");
                return;
            }
            if (!AssertRestorePointReady("Install Runtime: " + sw.Name)) return;

            string dlUrl = (OSInfo.Family == "Win7" || OSInfo.Family == "Win8" || OSInfo.Family == "Win81") ? sw.UrlLegacy : sw.UrlWin1011;
            string methodLabel = OSInfo.HasWinget ? "Official Microsoft Winget (+ Direct Link Fallback)" : "Direct Official Microsoft Download Link";
            if (!ShowPermissionDialog("Install Core Runtime: " + sw.Name,
                string.Format("{0}\n\nMethod: {1}", sw.Desc, methodLabel),
                "Reversible: Yes (Uninstall option available)")) return;

            bool ok = false;
            string method = "DirectLink";

            if (DummyMode)
            {
                WriteAppLog("[SIMULATION] Installing " + sw.WingetId + "...", "DUMMY");
                ok = true;
                method = "Winget-Sim";
            }
            else if (OSInfo.HasWinget && !string.IsNullOrEmpty(sw.WingetId))
            {
                WriteAppLog(string.Format("Installing {0} via Microsoft Winget ({1})...", sw.Name, sw.WingetId), "INSTALL");
                int code = RunProcessWait("winget.exe", string.Format("install --id {0} -e --accept-source-agreements --accept-package-agreements", sw.WingetId));
                if (code == 0 || code == -1978335189)
                {
                    ok = true;
                    method = "Winget";
                }
                else
                {
                    WriteAppLog(string.Format("Winget returned exit code {0}. Offering official direct download link...", code), "WARN");
                }
            }
            else
            {
                WriteAppLog(string.Format("Winget is unavailable on {0}. Providing official direct download link...", OSInfo.Family), "INFO");
            }

            if (ok)
            {
                State.Apps[sw.Id] = new AppBackup {
                    InstalledByTool = true,
                    InstalledAt = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss"),
                    Method = method,
                    WingetId = sw.WingetId
                };
                SaveSuiteState();
                WriteAppLog("Installed & verified: " + sw.Name, "SUCCESS");
                RenderAllDynamicViews();
            }
            else
            {
                if (ShowPermissionDialog("Auto-Install Unavailable - Open Official Link?",
                    string.Format("Official download link for {0}:\n{1}", sw.Name, dlUrl), "Official Microsoft Download Page"))
                {
                    WriteAppLog("Opening official link: " + dlUrl, "LINK");
                    if (!DummyMode) OpenShellTarget(dlUrl);
                }
            }
        }

        private static void InvokeUninstallSoftware(SoftwareDef sw, bool skipPrompt)
        {
            if (!skipPrompt)
            {
                if (!AssertRestorePointReady("Uninstall Runtime: " + sw.Name)) return;
                if (!ShowPermissionDialog("Uninstall Runtime: " + sw.Name,
                    string.Format("Package {0} will be removed from your system.", sw.WingetId),
                    "Reversible: Yes (You can reinstall anytime)")) return;
            }

            if (DummyMode)
            {
                if (State.Apps.ContainsKey(sw.Id)) State.Apps[sw.Id].InstalledByTool = false;
                SaveSuiteState();
                WriteAppLog("[SIMULATION] Uninstalled " + sw.Name + ".", "DUMMY");
                RenderAllDynamicViews();
                return;
            }

            if (OSInfo.HasWinget && !string.IsNullOrEmpty(sw.WingetId))
            {
                WriteAppLog("Uninstalling " + sw.Name + " via Winget...", "UNINSTALL");
                int code = RunProcessWait("winget.exe", string.Format("uninstall --id {0} -e", sw.WingetId));
                if (code == 0)
                {
                    if (State.Apps.ContainsKey(sw.Id)) State.Apps[sw.Id].InstalledByTool = false;
                    SaveSuiteState();
                    WriteAppLog("Uninstalled: " + sw.Name, "SUCCESS");
                    RenderAllDynamicViews();
                    return;
                }
            }
            WriteAppLog("Automatic uninstall did not complete. You can also remove it via Control Panel (appwiz.cpl).", "WARN");
        }

        private static void InvokeWhqlDriverInstall()
        {
            if (!AssertRestorePointReady("1-Click WHQL Driver Install")) return;
            if (!ShowPermissionDialog("1-Click Official WHQL Driver Scan & Install",
                string.Format("Searches Microsoft Windows Update for OS-matched ({0}) digitally signed WHQL hardware drivers only.", OSInfo.Family),
                "Reversible: Device Manager > Roll Back Driver")) return;

            if (DummyMode)
            {
                WriteAppLog("[SIMULATION] Scanning Microsoft WHQL Catalog for " + OSInfo.Family + "...", "DUMMY");
                if (ShowPermissionDialog("Install 1 Official WHQL Driver?", "Driver: Intel Management Engine Interface (Microsoft Signed)", "Reversible: Yes"))
                {
                    ProblemDrivers.Clear();
                    WriteAppLog("[SIMULATION] Official WHQL driver installed. Missing drivers: 0.", "SUCCESS");
                    RenderDriversView();
                }
                return;
            }

            WriteAppLog("Querying Microsoft Windows Update WHQL Catalog (15-45 seconds)...", "DRIVER");
            try
            {
                Type sessionType = Type.GetTypeFromProgID("Microsoft.Update.Session");
                if (sessionType == null)
                {
                    WriteAppLog("Windows Update COM API unavailable on this system. Use the MS Catalog / Vendor buttons below.", "WARN");
                    return;
                }
                object session = Activator.CreateInstance(sessionType);
                object searcher = sessionType.InvokeMember("CreateUpdateSearcher", BindingFlags.InvokeMethod, null, session, null);
                object searchRes = searcher.GetType().InvokeMember("Search", BindingFlags.InvokeMethod, null, searcher, new object[] { "IsInstalled=0 and Type='Driver'" });
                object updates = searchRes.GetType().InvokeMember("Updates", BindingFlags.GetProperty, null, searchRes, null);
                int count = Convert.ToInt32(updates.GetType().InvokeMember("Count", BindingFlags.GetProperty, null, updates, null));

                if (count == 0)
                {
                    WriteAppLog("No pending WHQL drivers found on Windows Update. Use the direct MS Catalog or Vendor portal buttons below.", "INFO");
                    return;
                }

                List<string> titles = new List<string>();
                for (int i = 0; i < count; i++)
                {
                    object upd = updates.GetType().InvokeMember("Item", BindingFlags.GetProperty, null, updates, new object[] { i });
                    string title = Convert.ToString(upd.GetType().InvokeMember("Title", BindingFlags.GetProperty, null, upd, null));
                    titles.Add(" - " + title);
                }
                WriteAppLog(string.Format("Found {0} official WHQL driver update(s).", count), "DRIVER");

                if (ShowPermissionDialog(string.Format("Download & Install {0} Official WHQL Driver(s)?", count),
                    string.Join("\n", titles.ToArray()), "Reversible: Device Manager > Roll Back Driver"))
                {
                    Type collType = Type.GetTypeFromProgID("Microsoft.Update.UpdateColl");
                    object coll = Activator.CreateInstance(collType);
                    for (int i = 0; i < count; i++)
                    {
                        object upd = updates.GetType().InvokeMember("Item", BindingFlags.GetProperty, null, updates, new object[] { i });
                        collType.InvokeMember("Add", BindingFlags.InvokeMethod, null, coll, new object[] { upd });
                    }

                    object dl = sessionType.InvokeMember("CreateUpdateDownloader", BindingFlags.InvokeMethod, null, session, null);
                    dl.GetType().InvokeMember("Updates", BindingFlags.SetProperty, null, dl, new object[] { coll });
                    WriteAppLog("Downloading official WHQL drivers...", "DRIVER");
                    dl.GetType().InvokeMember("Download", BindingFlags.InvokeMethod, null, dl, null);

                    object inst = sessionType.InvokeMember("CreateUpdateInstaller", BindingFlags.InvokeMethod, null, session, null);
                    inst.GetType().InvokeMember("Updates", BindingFlags.SetProperty, null, inst, new object[] { coll });
                    WriteAppLog("Installing official WHQL drivers...", "DRIVER");
                    object res = inst.GetType().InvokeMember("Install", BindingFlags.InvokeMethod, null, inst, null);
                    object rCode = res.GetType().InvokeMember("ResultCode", BindingFlags.GetProperty, null, res, null);
                    object rBoot = res.GetType().InvokeMember("RebootRequired", BindingFlags.GetProperty, null, res, null);
                    WriteAppLog(string.Format("Driver installation complete | ResultCode: {0} | RebootRequired: {1}", rCode, rBoot), "SUCCESS");
                }
            }
            catch (Exception ex)
            {
                WriteAppLog("Windows Update Driver API error: " + ex.Message + " - Use direct MS Catalog or Vendor portal buttons below.", "WARN");
            }
        }

        private static void InvokeMaintAction(MaintToolDef m)
        {
            if (m.Action == "RestartPC") { InvokeRestartPC(); return; }
            if (m.Action == "FlushDns" || m.Action == "NetReset" || m.Action == "CleanTemp" || m.Action == "RestartExplorer" || m.Action == "SfcScan")
            {
                if (!AssertRestorePointReady(m.Name)) return;
            }
            if (!ShowPermissionDialog("Run Tool: " + m.Name, m.Desc, "Safe Maintenance Action")) return;

            switch (m.Action)
            {
                case "FlushDns":
                {
                    if (DummyMode) { WriteAppLog("[SIMULATION] DNS Resolver Cache flushed successfully.", "SUCCESS"); return; }
                    RunCommandCapture("ipconfig.exe", "/flushdns", 8000);
                    WriteAppLog("Windows DNS Resolver Cache flushed successfully!", "SUCCESS");
                    break;
                }
                case "NetReset":
                {
                    if (DummyMode) { WriteAppLog("[SIMULATION] Executed full Network Stack Reset (Release/Renew/FlushDNS/Winsock/TCP-IP).", "SUCCESS"); return; }
                    WriteAppLog("Resetting Network Stack (Winsock + TCP/IP + DNS + DHCP Renew)...", "NET");
                    RunCommandCapture("ipconfig.exe", "/flushdns", 8000);
                    RunCommandCapture("netsh.exe", "winsock reset", 8000);
                    RunCommandCapture("netsh.exe", "int ip reset", 8000);
                    RunCommandCapture("ipconfig.exe", "/release", 8000);
                    RunCommandCapture("ipconfig.exe", "/renew", 12000);
                    WriteAppLog("Full Network Stack Reset complete! Restart your PC for best results.", "SUCCESS");
                    break;
                }
                case "GpuReset":
                {
                    if (DummyMode) { WriteAppLog("[SIMULATION] Triggered Live Graphics Driver Reset (Win+Ctrl+Shift+B).", "SUCCESS"); return; }
                    WriteAppLog("Triggering official Windows Graphics Driver Reset (Win+Ctrl+Shift+B)... Screen will blink briefly.", "GPU");
                    try
                    {
                        WinGpuReset.TriggerDriverRestart();
                        WriteAppLog("Graphics Driver Reset triggered successfully!", "SUCCESS");
                    }
                    catch (Exception ex)
                    {
                        WriteAppLog("Graphics Reset trigger error: " + ex.Message, "WARN");
                    }
                    break;
                }
                case "CleanTemp":
                {
                    if (DummyMode) { WriteAppLog("[SIMULATION] Cleared 538 MB from Temp, DirectX & NVIDIA Shader Caches.", "SUCCESS"); return; }
                    string localApp = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
                    string sysRoot = Environment.GetEnvironmentVariable("SystemRoot") ?? @"C:\Windows";
                    string[] paths = new string[] {
                        Path.GetTempPath(),
                        Path.Combine(sysRoot, "Temp"),
                        Path.Combine(localApp, "D3DSCache"),
                        Path.Combine(localApp, @"NVIDIA\DXCache"),
                        Path.Combine(localApp, @"NVIDIA\GLCache")
                    };
                    long freed = 0;
                    foreach (string p in paths)
                    {
                        if (!Directory.Exists(p)) continue;
                        try
                        {
                            foreach (string f in Directory.GetFiles(p, "*", SearchOption.AllDirectories))
                            {
                                try
                                {
                                    FileInfo fi = new FileInfo(f);
                                    long sz = fi.Length;
                                    fi.IsReadOnly = false;
                                    fi.Delete();
                                    freed += sz;
                                }
                                catch { }
                            }
                        }
                        catch { }
                    }
                    WriteAppLog(string.Format("Cleaned {0:0.0} MB from Temp, DirectX & NVIDIA Shader Caches.", freed / 1048576.0), "SUCCESS");
                    break;
                }
                case "RestartExplorer":
                {
                    if (DummyMode) { WriteAppLog("[SIMULATION] Restarted Windows Explorer (explorer.exe).", "SUCCESS"); return; }
                    foreach (Process pr in Process.GetProcessesByName("explorer"))
                    {
                        try { pr.Kill(); } catch { }
                    }
                    Thread.Sleep(500);
                    if (Process.GetProcessesByName("explorer").Length == 0) OpenShellTarget("explorer.exe");
                    WriteAppLog("Windows Explorer restarted cleanly!", "SUCCESS");
                    break;
                }
                case "DismCheck":
                {
                    if (DummyMode) { WriteAppLog("[SIMULATION] DISM CheckHealth: No component store corruption detected.", "SUCCESS"); return; }
                    WriteAppLog("Running DISM /Online /Cleanup-Image /CheckHealth...", "SCAN");
                    string outStr = RunCommandCapture("dism.exe", "/Online /Cleanup-Image /CheckHealth", 30000);
                    string compact = Regex.Replace(outStr, @"\s+", " ").Trim();
                    WriteAppLog("DISM Result: " + compact, "INFO");
                    break;
                }
                case "SfcScan":
                {
                    if (DummyMode) { WriteAppLog("[SIMULATION] Launched sfc /scannow in elevated console.", "SUCCESS"); return; }
                    ProcessStartInfo psi = new ProcessStartInfo("cmd.exe", "/k sfc /scannow");
                    psi.UseShellExecute = true;
                    Process.Start(psi);
                    WriteAppLog("Launched 'sfc /scannow' in a separate elevated console window.", "INFO");
                    break;
                }
                case "TopRam":
                {
                    Dictionary<string, long> ramMap = new Dictionary<string, long>(StringComparer.OrdinalIgnoreCase);
                    foreach (Process pr in Process.GetProcesses())
                    {
                        try
                        {
                            string pn = pr.ProcessName;
                            long ws = pr.WorkingSet64;
                            if (ramMap.ContainsKey(pn)) ramMap[pn] += ws;
                            else ramMap[pn] = ws;
                        }
                        catch { }
                    }
                    string[] top10 = ramMap.OrderByDescending(kv => kv.Value).Take(10)
                        .Select(kv => string.Format("{0}({1}MB)", kv.Key, Math.Round(kv.Value / 1048576.0))).ToArray();
                    WriteAppLog("Top 10 RAM Processes: " + string.Join(", ", top10), "INFO");
                    break;
                }
            }
        }

        private static void InvokeResetAllToDefault()
        {
            if (!AssertRestorePointReady("Reset All Settings to Default")) return;

            List<TweakDef> appliedTweaks = TweakCatalog.Where(t => State.Tweaks.ContainsKey(t.Id) && State.Tweaks[t.Id].Applied).ToList();
            List<SoftwareDef> toolApps = SoftwareCatalog.Where(s => State.Apps.ContainsKey(s.Id) && State.Apps[s.Id].InstalledByTool).ToList();

            string msg = string.Format("Vault-tracked Tweaks to Restore: {0}\nStudio-installed Runtimes found: {1}\n\nAll modified registry keys, Power Plan GUIDs, BCD timer flags, and Hibernation settings will be restored to their exact original pre-tool values.",
                appliedTweaks.Count, toolApps.Count);

            if (!ShowPermissionDialog("RESET ALL TO DEFAULT VALUES", msg, "Full Permanent Vault Rollback")) return;

            foreach (TweakDef tw in appliedTweaks) InvokeRevertTweak(tw, true);

            if (toolApps.Count > 0)
            {
                string appList = string.Join(", ", toolApps.Select(a => a.Name).ToArray());
                if (ShowPermissionDialog("Uninstall Studio-Installed Runtimes Too?",
                    string.Format("Would you also like to uninstall these {0} runtime(s)?\n{1}", toolApps.Count, appList),
                    "Optional: Select NO to keep core gaming runtimes installed"))
                {
                    foreach (SoftwareDef sw in toolApps) InvokeUninstallSoftware(sw, true);
                }
            }

            if (ShowPermissionDialog("Restore Windows Factory Power Schemes?",
                "Optional: Run 'powercfg -restoredefaultschemes' to reset all Windows Power Plans to factory defaults?", "Optional step"))
            {
                if (!DummyMode) RunCommandCapture("powercfg.exe", "-restoredefaultschemes", 8000);
                WriteAppLog("Windows Power Schemes restored to factory defaults.", "REVERT");
            }

            WriteAppLog("RESET ALL TO DEFAULT COMPLETE! A reboot is recommended for kernel, MPO, and HAGS changes.", "SUCCESS");
            RenderAllDynamicViews();
        }
    }
}

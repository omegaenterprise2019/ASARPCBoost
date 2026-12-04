# ==============================================================================
# RINGER STUDIO feat. Aaditya, Siddharth and Ruke (v5.1 PRO - MODERN WPF SUITE)
# Full A-to-Z Gaming Audit | Accurate Zero-False-WARN Detection
# Permanent Dual-Saved Backup Vault | Step 0 Restore Point | Basic & Pro Tools
# Multi-Windows Aware: Windows 7 SP1 / 8 / 8.1 / 10 / 11
# ==============================================================================

param(
    [switch]$DummyMode
)

$ErrorActionPreference = "SilentlyContinue"
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}

Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase

# Safe Win32 helper for Native Windows Graphics Driver Reset (Win+Ctrl+Shift+B)
$GpuResetCode = @"
using System;
using System.Runtime.InteropServices;
using System.Threading;
public static class WinGpuReset {
    [DllImport("user32.dll")]
    private static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, UIntPtr dwExtraInfo);
    private const uint KEYEVENTF_KEYUP = 0x0002;
    private const byte VK_LWIN = 0x5B;
    private const byte VK_CONTROL = 0x11;
    private const byte VK_SHIFT = 0x10;
    private const byte VK_B = 0x42;
    public static void TriggerDriverRestart() {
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
"@
try { Add-Type -TypeDefinition $GpuResetCode -ErrorAction SilentlyContinue } catch {}

# ------------------------------------------------------------------------------
# GLOBAL STATE & DUAL-SAVED PERMANENT VAULT PATHS (SURVIVES MONTHS & REBOOTS)
# ------------------------------------------------------------------------------
$Script:AppVersion   = "5.2"
$Script:AppBrand     = "Ringer Studio feat. Aaditya, Siddharth and Ruke"
$Script:AppDir       = if ($MyInvocation.MyCommand.Path) { Split-Path -Parent $MyInvocation.MyCommand.Path } else { [System.AppDomain]::CurrentDomain.BaseDirectory }
$Script:DataDir      = Join-Path $env:ProgramData "Ringer_Studio"
$Script:MirrorDir    = Join-Path $env:LOCALAPPDATA "Ringer_Studio"
$Script:RegBackupDir = Join-Path $Script:DataDir "reg_backups"
$Script:StateFile    = if ($DummyMode) { Join-Path $env:TEMP "Ringer_Studio_Dummy_v5.json" } else { Join-Path $Script:DataDir "vault_v5.json" }
$Script:MirrorFile   = if ($DummyMode) { Join-Path $env:TEMP "Ringer_Studio_Dummy_v5_mirror.json" } else { Join-Path $Script:MirrorDir "vault_v5_mirror.json" }
$Script:LegacyState  = Join-Path (Join-Path $env:ProgramData "PC_Engineer_Studio") "vault_v5.json"

$Script:LastReportPath = ""
$Script:AuditResults   = New-Object System.Collections.Generic.List[PSObject]
$Script:ProblemDrivers = New-Object System.Collections.Generic.List[PSObject]
$Script:PassCount = 0; $Script:WarnCount = 0; $Script:FailCount = 0; $Script:InfoCount = 0
$Script:AuditScore = 100
$Script:CurrentFilter = "ALL"
$Script:IsScanning = $false
$Script:CancelScan = $false
$Script:RestartScanRequested = $false

foreach ($dir in @($Script:DataDir, $Script:MirrorDir, $Script:RegBackupDir)) {
    if (-not (Test-Path $dir)) {
        try { New-Item -Path $dir -ItemType Directory -Force | Out-Null } catch {}
    }
}

# ------------------------------------------------------------------------------
# EMBEDDED XAML DEFINITIONS
# ------------------------------------------------------------------------------
$Script:MainXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Ringer Studio feat. Aaditya, Siddharth and Ruke"
        Height="800" Width="1260" MinHeight="660" MinWidth="1040"
        WindowStartupLocation="CenterScreen"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent"
        ResizeMode="CanResizeWithGrip">
    <Window.Resources>
        <SolidColorBrush x:Key="BgDeep" Color="#080C14"/>
        <SolidColorBrush x:Key="BgSidebar" Color="#0C1220"/>
        <SolidColorBrush x:Key="BgCard" Color="#111827"/>
        <SolidColorBrush x:Key="BorderSubtle" Color="#1F2937"/>
        <SolidColorBrush x:Key="AccentBlue" Color="#3FA0ED"/>
        <SolidColorBrush x:Key="AccentPurple" Color="#990DDF"/>

        <!-- SIDEBAR NAVIGATION BUTTON WITH CLEAR HOVER + PRESSED + ACTIVE STATES -->
        <Style x:Key="NavBtnStyle" TargetType="Button">
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Foreground" Value="#CBD5E1"/>
            <Setter Property="BorderBrush" Value="Transparent"/>
            <Setter Property="BorderThickness" Value="3,0,0,0"/>
            <Setter Property="HorizontalContentAlignment" Value="Left"/>
            <Setter Property="Padding" Value="13,11"/>
            <Setter Property="Margin" Value="0,3"/>
            <Setter Property="FontSize" Value="13"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}"
                                CornerRadius="8" Padding="{TemplateBinding Padding}">
                            <ContentPresenter VerticalAlignment="Center" HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#1B2845"/>
                                <Setter TargetName="bd" Property="BorderBrush" Value="#3FA0ED"/>
                                <Setter Property="Foreground" Value="#FFFFFF"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#253860"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- PRIMARY BLUE BUTTON -->
        <Style x:Key="PrimaryBtn" TargetType="Button">
            <Setter Property="Background" Value="#2E8EE0"/>
            <Setter Property="Foreground" Value="#FFFFFF"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="FontSize" Value="12.5"/>
            <Setter Property="Padding" Value="14,8"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="7" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#52B0FF"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#1E6FB8"/>
                            </Trigger>
                                                    <Trigger Property="IsEnabled" Value="False">
                                <Setter TargetName="bd" Property="Background" Value="#1E3A5F"/>
                                <Setter TargetName="bd" Property="Opacity" Value="0.45"/>
                                <Setter Property="Cursor" Value="Arrow"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- PURPLE ACCENT BUTTON -->
        <Style x:Key="PurpleBtn" TargetType="Button">
            <Setter Property="Background" Value="#8A14CC"/>
            <Setter Property="Foreground" Value="#FFFFFF"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="FontSize" Value="12.5"/>
            <Setter Property="Padding" Value="14,8"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="7" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#B02EF5"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#6B0DA1"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- GREEN SUCCESS / APPLY BUTTON -->
        <Style x:Key="GreenBtn" TargetType="Button">
            <Setter Property="Background" Value="#16A34A"/>
            <Setter Property="Foreground" Value="#FFFFFF"/>
            <Setter Property="FontWeight" Value="Bold"/>
            <Setter Property="FontSize" Value="12"/>
            <Setter Property="Padding" Value="13,7"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="7" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#22C55E"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#15803D"/>
                            </Trigger>
                                                    <Trigger Property="IsEnabled" Value="False">
                                <Setter TargetName="bd" Property="Background" Value="#14532D"/>
                                <Setter TargetName="bd" Property="Opacity" Value="0.45"/>
                                <Setter Property="Cursor" Value="Arrow"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- AMBER / REVERT BUTTON -->
        <Style x:Key="WarnBtn" TargetType="Button">
            <Setter Property="Background" Value="#D97706"/>
            <Setter Property="Foreground" Value="#FFFFFF"/>
            <Setter Property="FontWeight" Value="Bold"/>
            <Setter Property="FontSize" Value="12"/>
            <Setter Property="Padding" Value="13,7"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="7" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#F59E0B"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#B45309"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- SECONDARY / GHOST BUTTON -->
        <Style x:Key="SecondaryBtn" TargetType="Button">
            <Setter Property="Background" Value="#1A2336"/>
            <Setter Property="Foreground" Value="#E2E8F0"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="FontSize" Value="12"/>
            <Setter Property="Padding" Value="12,7"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="BorderBrush" Value="#334155"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="7" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#2A3954"/>
                                <Setter TargetName="bd" Property="BorderBrush" Value="#3FA0ED"/>
                                <Setter Property="Foreground" Value="#FFFFFF"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#1E293B"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- DANGER / RESET / UNINSTALL BUTTON -->
        <Style x:Key="DangerBtn" TargetType="Button">
            <Setter Property="Background" Value="#DC2626"/>
            <Setter Property="Foreground" Value="#FFFFFF"/>
            <Setter Property="FontWeight" Value="Bold"/>
            <Setter Property="FontSize" Value="12"/>
            <Setter Property="Padding" Value="13,7"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="7" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#EF4444"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#991B1B"/>
                            </Trigger>
                                                    <Trigger Property="IsEnabled" Value="False">
                                <Setter TargetName="bd" Property="Background" Value="#7F1D1D"/>
                                <Setter TargetName="bd" Property="Opacity" Value="0.45"/>
                                <Setter Property="Cursor" Value="Arrow"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- WINDOW CHROME BUTTONS -->
        <Style x:Key="WinCtrlBtn" TargetType="Button">
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Foreground" Value="#94A3B8"/>
            <Setter Property="Width" Value="38"/>
            <Setter Property="Height" Value="30"/>
            <Setter Property="FontSize" Value="13"/>
            <Setter Property="FontWeight" Value="Bold"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="6">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#253450"/>
                                <Setter Property="Foreground" Value="#FFFFFF"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#3FA0ED"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="WinCloseBtn" TargetType="Button" BasedOn="{StaticResource WinCtrlBtn}">
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="6">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#DC2626"/>
                                <Setter Property="Foreground" Value="#FFFFFF"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#991B1B"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
    </Window.Resources>

    <Border Background="{StaticResource BgDeep}" BorderBrush="#293852" BorderThickness="1.2" CornerRadius="12">
        <Grid>
            <Grid.RowDefinitions>
                <RowDefinition Height="52"/>
                <RowDefinition Height="*"/>
                <RowDefinition Height="116"/>
            </Grid.RowDefinitions>

            <!-- TOP HEADER / CUSTOM TITLE BAR -->
            <Border x:Name="TitleBar" Grid.Row="0" Background="#0C1220" BorderBrush="#1F2937" BorderThickness="0,0,0,1" CornerRadius="12,12,0,0" Padding="18,0,12,0">
                <Grid>
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="Auto"/>
                        <ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="Auto"/>
                    </Grid.ColumnDefinitions>

                    <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                        <Border Width="11" Height="11" CornerRadius="6" Margin="0,0,10,0">
                            <Border.Background>
                                <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
                                    <GradientStop Color="#3FA0ED" Offset="0"/>
                                    <GradientStop Color="#990DDF" Offset="1"/>
                                </LinearGradientBrush>
                            </Border.Background>
                        </Border>
                        <TextBlock Text="RINGER STUDIO" Foreground="#F8FAFC" FontSize="15" FontWeight="Bold" VerticalAlignment="Center"/>
                        <TextBlock Text="feat. Aaditya, Siddharth and Ruke" Foreground="#C4B5FD" FontSize="12" FontWeight="SemiBold" Margin="8,1,0,0" VerticalAlignment="Center"/>
                        <Border Background="#17253D" BorderBrush="#3FA0ED" BorderThickness="1" CornerRadius="5" Padding="6,2" Margin="10,0,0,0" VerticalAlignment="Center">
                            <TextBlock Text="v5.2 PRO" Foreground="#3FA0ED" FontSize="10.5" FontWeight="Bold"/>
                        </Border>
                        <Border Background="#1E1B2E" BorderBrush="#990DDF" BorderThickness="1" CornerRadius="5" Padding="8,2" Margin="8,0,0,0" VerticalAlignment="Center">
                            <TextBlock x:Name="TxtBadgeOS" Text="DETECTING OS..." Foreground="#D8B4FE" FontSize="10.5" FontWeight="SemiBold"/>
                        </Border>
                        <Border x:Name="BadgeRestoreOk" Visibility="Collapsed" Background="#052E16" BorderBrush="#22C55E" BorderThickness="1" CornerRadius="5" Padding="8,2" Margin="8,0,0,0" VerticalAlignment="Center">
                            <TextBlock Text="RESTORE POINT SAVED" Foreground="#4ADE80" FontSize="10.5" FontWeight="Bold"/>
                        </Border>
                        <Border x:Name="BadgeDummy" Visibility="Collapsed" Background="#3B0764" BorderBrush="#C084FC" BorderThickness="1" CornerRadius="5" Padding="8,2" Margin="8,0,0,0" VerticalAlignment="Center">
                            <TextBlock Text="DUMMY SIMULATION MODE (ZERO REAL CHANGES)" Foreground="#F5D0FE" FontSize="10.5" FontWeight="Bold"/>
                        </Border>
                    </StackPanel>

                    <StackPanel Grid.Column="2" Orientation="Horizontal" VerticalAlignment="Center">
                        <Button x:Name="BtnMin" Style="{StaticResource WinCtrlBtn}" Content="_" ToolTip="Minimize"/>
                        <Button x:Name="BtnMax" Style="{StaticResource WinCtrlBtn}" Content="[]" ToolTip="Maximize / Restore"/>
                        <Button x:Name="BtnClose" Style="{StaticResource WinCloseBtn}" Content="X" ToolTip="Close"/>
                    </StackPanel>
                </Grid>
            </Border>

            <!-- MAIN WORKSPACE -->
            <Grid Grid.Row="1">
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="248"/>
                    <ColumnDefinition Width="*"/>
                </Grid.ColumnDefinitions>

                <!-- LEFT SIDEBAR -->
                <Border Grid.Column="0" Background="{StaticResource BgSidebar}" BorderBrush="#1F2937" BorderThickness="0,0,1,0" Padding="14,16">
                    <DockPanel LastChildFill="True">
                        <!-- SCORE CARD AT TOP -->
                        <Border DockPanel.Dock="Top" Background="#111827" BorderBrush="#263248" BorderThickness="1" CornerRadius="10" Padding="14" Margin="0,0,0,12">
                            <StackPanel>
                                <Grid>
                                    <TextBlock Text="GAMING READINESS" Foreground="#94A3B8" FontSize="10.5" FontWeight="Bold"/>
                                    <TextBlock x:Name="TxtScore" Text="-- / 100" HorizontalAlignment="Right" Foreground="#22C55E" FontSize="18" FontWeight="Bold"/>
                                </Grid>
                                <ProgressBar x:Name="PbScore" Height="7" Minimum="0" Maximum="100" Value="0" Margin="0,8,0,8" Background="#1E293B" Foreground="#22C55E" BorderThickness="0"/>
                                <TextBlock x:Name="TxtMiniStats" Text="Manual Mode - Click Start Scan" Foreground="#94A3B8" FontSize="11"/>
                            </StackPanel>
                        </Border>

                        <!-- MANUAL RESTORE POINT + PC RESTART QUICK BUTTONS IN SIDEBAR -->
                        <Button x:Name="BtnSidebarRestore" DockPanel.Dock="Top" Style="{StaticResource PurpleBtn}" Content="+ Create Restore Point (Manual)" Margin="0,0,0,8" Padding="10,8"/>
                        <Button x:Name="BtnSidebarRestartPC" DockPanel.Dock="Top" Style="{StaticResource DangerBtn}" Content="Restart PC" Margin="0,0,0,14" Padding="10,8"/>

                        <!-- BOTTOM PERMANENT VAULT STATUS -->
                        <Border DockPanel.Dock="Bottom" Background="#0F172A" BorderBrush="#1E293B" BorderThickness="1" CornerRadius="8" Padding="10" Margin="0,10,0,0">
                            <StackPanel>
                                <TextBlock Text="PERMANENT BACKUP VAULT" Foreground="#3FA0ED" FontSize="10" FontWeight="Bold"/>
                                <TextBlock x:Name="TxtVaultSummary" Text="0 Tweaks | 0 Runtimes Tracked" Foreground="#CBD5E1" FontSize="11.5" Margin="0,3,0,0"/>
                                <TextBlock Text="Dual-Saved (Reversible Anytime)" Foreground="#22C55E" FontSize="10.5" Margin="0,2,0,0"/>
                            </StackPanel>
                        </Border>

                        <!-- NAVIGATION BUTTONS -->
                        <ScrollViewer VerticalScrollBarVisibility="Auto">
                            <StackPanel>
                                <TextBlock Text="CONTROL CENTER" Foreground="#64748B" FontSize="10" FontWeight="Bold" Margin="8,0,0,6"/>
                                <Button x:Name="NavAudit" Style="{StaticResource NavBtnStyle}" Content="1. Deep Gaming Audit"/>
                                <Button x:Name="NavStatus" Style="{StaticResource NavBtnStyle}" Content="2. Status &amp; Persistence"/>
                                <Button x:Name="NavDrivers" Style="{StaticResource NavBtnStyle}" Content="3. Missing Drivers"/>
                                <Button x:Name="NavSoftware" Style="{StaticResource NavBtnStyle}" Content="4. Core Gaming Runtimes"/>
                                <Button x:Name="NavTweaks" Style="{StaticResource NavBtnStyle}" Content="5. Gaming &amp; OS Tweaks"/>
                                <Button x:Name="NavMaint" Style="{StaticResource NavBtnStyle}" Content="6. Basic &amp; Pro Tools"/>
                                <Button x:Name="NavReset" Style="{StaticResource NavBtnStyle}" Content="7. Backup, Revert &amp; Reset"/>
                            </StackPanel>
                        </ScrollViewer>
                    </DockPanel>
                </Border>

                <!-- RIGHT CONTENT AREA -->
                <Grid Grid.Column="1" Background="{StaticResource BgDeep}" Margin="18,14,18,10">

                    <!-- VIEW 1: DEEP AUDIT -->
                    <DockPanel x:Name="ViewAudit" Visibility="Visible">
                        <Grid DockPanel.Dock="Top" Margin="0,0,0,10">
                            <Grid.ColumnDefinitions>
                                <ColumnDefinition Width="*"/>
                                <ColumnDefinition Width="Auto"/>
                            </Grid.ColumnDefinitions>
                            <StackPanel>
                                <TextBlock Text="Phase 1: Full A-to-Z Gaming &amp; System Audit" Foreground="#F8FAFC" FontSize="19.5" FontWeight="Bold"/>
                                <TextBlock Text="100% Read-Only Deep Scan: Hardware, BIOS, Tweaks, Power, Display, Storage, 7d Crash Logs, Network &amp; Drivers" Foreground="#94A3B8" FontSize="12" Margin="0,2,0,0"/>
                            </StackPanel>
                            <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center">
                                <Button x:Name="BtnStartScan" Style="{StaticResource GreenBtn}" Content="Start Scan" Margin="0,0,6,0"/>
                                <Button x:Name="BtnStopScan" Style="{StaticResource DangerBtn}" Content="Stop Scan" IsEnabled="False" Margin="0,0,6,0"/>
                                <Button x:Name="BtnRestartScan" Style="{StaticResource PrimaryBtn}" Content="Restart Scan" Margin="0,0,6,0"/>
                                <Button x:Name="BtnExportHtml" Style="{StaticResource SecondaryBtn}" Content="HTML Report"/>
                            </StackPanel>
                        </Grid>

                        <!-- STEP 0 RESTORE POINT SAFETY BANNER -->
                        <Border x:Name="RestoreBanner" DockPanel.Dock="Top" Background="#1A132B" BorderBrush="#990DDF" BorderThickness="1" CornerRadius="8" Padding="12,8" Margin="0,0,0,10">
                            <Grid>
                                <Grid.ColumnDefinitions>
                                    <ColumnDefinition Width="*"/>
                                    <ColumnDefinition Width="Auto"/>
                                </Grid.ColumnDefinitions>
                                <StackPanel VerticalAlignment="Center">
                                    <TextBlock Text="STEP 0 MANDATORY GUARD: Kisi bhi edit se pehle Restore Point popup par YES zaroori hai (ya yahan se manual banayein)." Foreground="#F3E8FF" FontSize="12" FontWeight="SemiBold"/>
                                    <TextBlock x:Name="TxtRestoreBannerSub" Text="Yeh Windows ka official snapshot hai - iske alawa humara Permanent Backup Vault har tweak ko alag se bhi save karta hai." Foreground="#C4B5FD" FontSize="11"/>
                                </StackPanel>
                                <Button x:Name="BtnBannerRestore" Grid.Column="1" Style="{StaticResource PurpleBtn}" Content="Create Restore Point Now" Padding="12,6" VerticalAlignment="Center"/>
                            </Grid>
                        </Border>

                        <!-- SCAN PROGRESS BAR -->
                        <Border DockPanel.Dock="Top" Background="#111827" BorderBrush="#263248" BorderThickness="1" CornerRadius="8" Padding="12,7" Margin="0,0,0,10">
                            <Grid>
                                <Grid.ColumnDefinitions>
                                    <ColumnDefinition Width="*"/>
                                    <ColumnDefinition Width="220"/>
                                </Grid.ColumnDefinitions>
                                <TextBlock x:Name="TxtScanStep" Text="Manual Scan Mode Ready - Click Start Scan to run Full A-to-Z Audit." Foreground="#E2E8F0" FontSize="12" VerticalAlignment="Center"/>
                                <ProgressBar x:Name="PbScan" Grid.Column="1" Height="8" Minimum="0" Maximum="100" Value="0" Background="#1E293B" Foreground="#3FA0ED" BorderThickness="0" VerticalAlignment="Center"/>
                            </Grid>
                        </Border>

                        <!-- SUMMARY HARDWARE TILES -->
                        <UniformGrid DockPanel.Dock="Top" Columns="4" Margin="0,0,0,10">
                            <Border Background="#111827" BorderBrush="#1F2937" BorderThickness="1" CornerRadius="8" Padding="11" Margin="0,0,8,0">
                                <StackPanel>
                                    <TextBlock Text="CPU &amp; RAM" Foreground="#3FA0ED" FontSize="10.5" FontWeight="Bold"/>
                                    <TextBlock x:Name="CardCpuRam" Text="Click Start Scan..." Foreground="#F8FAFC" FontSize="11.5" FontWeight="SemiBold" TextWrapping="Wrap" Margin="0,4,0,0"/>
                                </StackPanel>
                            </Border>
                            <Border Background="#111827" BorderBrush="#1F2937" BorderThickness="1" CornerRadius="8" Padding="11" Margin="0,0,8,0">
                                <StackPanel>
                                    <TextBlock Text="GPU &amp; DISPLAY" Foreground="#C084FC" FontSize="10.5" FontWeight="Bold"/>
                                    <TextBlock x:Name="CardGpuDisp" Text="Click Start Scan..." Foreground="#F8FAFC" FontSize="11.5" FontWeight="SemiBold" TextWrapping="Wrap" Margin="0,4,0,0"/>
                                </StackPanel>
                            </Border>
                            <Border Background="#111827" BorderBrush="#1F2937" BorderThickness="1" CornerRadius="8" Padding="11" Margin="0,0,8,0">
                                <StackPanel>
                                    <TextBlock Text="STORAGE &amp; 7D LOGS" Foreground="#22C55E" FontSize="10.5" FontWeight="Bold"/>
                                    <TextBlock x:Name="CardStorage" Text="Click Start Scan..." Foreground="#F8FAFC" FontSize="11.5" FontWeight="SemiBold" TextWrapping="Wrap" Margin="0,4,0,0"/>
                                </StackPanel>
                            </Border>
                            <Border Background="#111827" BorderBrush="#1F2937" BorderThickness="1" CornerRadius="8" Padding="11">
                                <StackPanel>
                                    <TextBlock Text="DRIVERS &amp; NETWORK" Foreground="#F59E0B" FontSize="10.5" FontWeight="Bold"/>
                                    <TextBlock x:Name="CardNetDrv" Text="Click Start Scan..." Foreground="#F8FAFC" FontSize="11.5" FontWeight="SemiBold" TextWrapping="Wrap" Margin="0,4,0,0"/>
                                </StackPanel>
                            </Border>
                        </UniformGrid>

                        <!-- FILTER BAR -->
                        <StackPanel DockPanel.Dock="Top" Orientation="Horizontal" Margin="0,0,0,10">
                            <Button x:Name="FltAll" Style="{StaticResource PrimaryBtn}" Content="All Checks" Margin="0,0,6,0" Padding="10,5"/>
                            <Button x:Name="FltIssues" Style="{StaticResource SecondaryBtn}" Content="Issues Only (FAIL/WARN)" Margin="0,0,6,0" Padding="10,5"/>
                            <Button x:Name="FltDrivers" Style="{StaticResource SecondaryBtn}" Content="Drivers" Margin="0,0,6,0" Padding="10,5"/>
                            <Button x:Name="FltTweaks" Style="{StaticResource SecondaryBtn}" Content="Tweaks &amp; Power" Margin="0,0,6,0" Padding="10,5"/>
                            <Button x:Name="FltSoftware" Style="{StaticResource SecondaryBtn}" Content="Core Runtimes" Margin="0,0,6,0" Padding="10,5"/>
                            <Button x:Name="BtnNextControl" Style="{StaticResource PurpleBtn}" Content="Next: Fix &amp; Tweaks Center ->" Margin="14,0,0,0" Padding="12,5"/>
                        </StackPanel>

                        <!-- AUDIT RESULTS LIST -->
                        <ScrollViewer VerticalScrollBarVisibility="Auto">
                            <StackPanel x:Name="AuditListPanel"/>
                        </ScrollViewer>
                    </DockPanel>

                    <!-- VIEW 2: STATUS & PERSISTENCE -->
                    <DockPanel x:Name="ViewStatus" Visibility="Collapsed">
                        <Grid DockPanel.Dock="Top" Margin="0,0,0,12">
                            <StackPanel>
                                <TextBlock Text="Status &amp; Long-Term Persistence Dashboard" Foreground="#F8FAFC" FontSize="20" FontWeight="Bold"/>
                                <TextBlock Text="PC shutdown karke 2 mahine baad bhi kholein - exact dikhata hai kya Installed/Applied hai, kya Nahi, aur kya Reversible hai." Foreground="#94A3B8" FontSize="12.5" Margin="0,3,0,0"/>
                            </StackPanel>
                            <Button x:Name="BtnRefreshStatus" Style="{StaticResource SecondaryBtn}" Content="Refresh Live Status" HorizontalAlignment="Right" VerticalAlignment="Center"/>
                        </Grid>
                        <ScrollViewer VerticalScrollBarVisibility="Auto">
                            <StackPanel x:Name="StatusListPanel"/>
                        </ScrollViewer>
                    </DockPanel>

                    <!-- VIEW 3: MISSING DRIVERS -->
                    <DockPanel x:Name="ViewDrivers" Visibility="Collapsed">
                        <Grid DockPanel.Dock="Top" Margin="0,0,0,12">
                            <StackPanel>
                                <TextBlock Text="Deep Driver Center (WHQL 1-Click + Official Links)" Foreground="#F8FAFC" FontSize="20" FontWeight="Bold"/>
                                <TextBlock Text="Sirf Microsoft digitally signed OS-matched drivers install karta hai. Fail hone par exact Hardware ID ka official link deta hai." Foreground="#94A3B8" FontSize="12.5" Margin="0,3,0,0"/>
                            </StackPanel>
                            <Button x:Name="BtnWuDriverInstall" Style="{StaticResource PrimaryBtn}" Content="1-Click Official WHQL Driver Scan &amp; Install" HorizontalAlignment="Right" VerticalAlignment="Center"/>
                        </Grid>
                        <ScrollViewer VerticalScrollBarVisibility="Auto">
                            <StackPanel x:Name="DriverListPanel"/>
                        </ScrollViewer>
                    </DockPanel>

                    <!-- VIEW 4: CORE GAMING RUNTIMES ONLY (ZERO BLOAT) -->
                    <DockPanel x:Name="ViewSoftware" Visibility="Collapsed">
                        <Grid DockPanel.Dock="Top" Margin="0,0,0,12">
                            <StackPanel>
                                <TextBlock Text="Core Gaming Runtimes Only (Zero Bloat / No Faltu Apps)" Foreground="#F8FAFC" FontSize="20" FontWeight="Bold"/>
                                <TextBlock Text="Sirf games chalane ke liye zaroori Microsoft runtimes - accurate Registry/DLL detection (no false WARN on rescan)." Foreground="#94A3B8" FontSize="12.5" Margin="0,3,0,0"/>
                            </StackPanel>
                            <Button x:Name="BtnInstallAllRuntimes" Style="{StaticResource PrimaryBtn}" Content="Install Missing Runtimes (One-by-One Y/N)" HorizontalAlignment="Right" VerticalAlignment="Center"/>
                        </Grid>
                        <ScrollViewer VerticalScrollBarVisibility="Auto">
                            <StackPanel x:Name="SoftwareListPanel"/>
                        </ScrollViewer>
                    </DockPanel>

                    <!-- VIEW 5: GAMING & OS TWEAKS -->
                    <DockPanel x:Name="ViewTweaks" Visibility="Collapsed">
                        <Grid DockPanel.Dock="Top" Margin="0,0,0,12">
                            <StackPanel>
                                <TextBlock Text="Gaming &amp; OS Engineering Tweaks (Auto-Backup + Full Revert)" Foreground="#F8FAFC" FontSize="20" FontWeight="Bold"/>
                                <TextBlock Text="Ultimate Performance, MPO, HAGS, Mouse Pointer Precision, Game Mode, Game DVR, PCIe/USB, HPET, MMCSS - sab reversible." Foreground="#94A3B8" FontSize="12.5" Margin="0,3,0,0"/>
                            </StackPanel>
                            <Button x:Name="BtnApplyAllSafeTweaks" Style="{StaticResource GreenBtn}" Content="Apply Missing Tweaks (One-by-One Y/N)" HorizontalAlignment="Right" VerticalAlignment="Center"/>
                        </Grid>
                        <ScrollViewer VerticalScrollBarVisibility="Auto">
                            <StackPanel x:Name="TweaksListPanel"/>
                        </ScrollViewer>
                    </DockPanel>

                    <!-- VIEW 6: BASIC & PRO TOOLS -->
                    <DockPanel x:Name="ViewMaint" Visibility="Collapsed">
                        <StackPanel DockPanel.Dock="Top" Margin="0,0,0,12">
                            <TextBlock Text="Basic &amp; Pro Engineer Tools (Flush DNS, Net Reset, Graphics Reset &amp; More)" Foreground="#F8FAFC" FontSize="20" FontWeight="Bold"/>
                            <TextBlock Text="Sabhi 1-click troubleshooting utilities - har action se pehle explicit Yes/No confirmation popup khulega." Foreground="#94A3B8" FontSize="12.5" Margin="0,3,0,0"/>
                        </StackPanel>
                        <ScrollViewer VerticalScrollBarVisibility="Auto">
                            <StackPanel x:Name="MaintListPanel"/>
                        </ScrollViewer>
                    </DockPanel>

                    <!-- VIEW 7: BACKUP VAULT, REVERT & RESET ALL -->
                    <DockPanel x:Name="ViewReset" Visibility="Collapsed">
                        <Grid DockPanel.Dock="Top" Margin="0,0,0,14">
                            <StackPanel>
                                <TextBlock Text="Permanent Backup Vault, Individual Revert &amp; Reset All" Foreground="#F8FAFC" FontSize="20" FontWeight="Bold"/>
                                <TextBlock Text="Dual-saved vault (%ProgramData% + %LocalAppData% + .reg snapshot). 2 mahine baad bhi 100% original values par wapas aayega." Foreground="#94A3B8" FontSize="12.5" Margin="0,3,0,0"/>
                            </StackPanel>
                            <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
                                <Button x:Name="BtnRestorePoint" Style="{StaticResource PurpleBtn}" Content="Create Restore Point" Margin="0,0,8,0"/>
                                <Button x:Name="BtnResetAll" Style="{StaticResource DangerBtn}" Content="RESET ALL TO DEFAULT VALUES"/>
                            </StackPanel>
                        </Grid>
                        <ScrollViewer VerticalScrollBarVisibility="Auto">
                            <StackPanel x:Name="RevertListPanel"/>
                        </ScrollViewer>
                    </DockPanel>
                </Grid>
            </Grid>

            <!-- BOTTOM LIVE ACTIVITY LOG DRAWER -->
            <Border Grid.Row="2" Background="#060910" BorderBrush="#1F2937" BorderThickness="0,1,0,0" CornerRadius="0,0,12,12" Padding="14,7">
                <DockPanel>
                    <Grid DockPanel.Dock="Top" Margin="0,0,0,5">
                        <TextBlock Text="RINGER STUDIO LIVE ACTIVITY LOG" Foreground="#3FA0ED" FontSize="10.5" FontWeight="Bold" VerticalAlignment="Center"/>
                        <Button x:Name="BtnClearLog" Style="{StaticResource SecondaryBtn}" Content="Clear Log" Padding="8,2" FontSize="10.5" HorizontalAlignment="Right"/>
                    </Grid>
                    <TextBox x:Name="TxtLog" IsReadOnly="True" Background="#0A0F1A" Foreground="#CBD5E1" BorderBrush="#1E293B" BorderThickness="1"
                             FontFamily="Consolas" FontSize="11.5" VerticalScrollBarVisibility="Auto" TextWrapping="Wrap" Padding="8,5"/>
                </DockPanel>
            </Border>
        </Grid>
    </Border>
</Window>
'@

$Script:ModalXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Permission Required"
        Width="540" SizeToContent="Height"
        WindowStartupLocation="CenterOwner"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent"
        ResizeMode="NoResize" Topmost="True">
    <Window.Resources>
        <Style x:Key="ModalNoBtn" TargetType="Button">
            <Setter Property="Background" Value="#1E293B"/>
            <Setter Property="Foreground" Value="#F8FAFC"/>
            <Setter Property="BorderBrush" Value="#475569"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="7">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#334155"/>
                                <Setter TargetName="bd" Property="BorderBrush" Value="#94A3B8"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#0F172A"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="ModalYesBtn" TargetType="Button">
            <Setter Property="Background" Value="#16A34A"/>
            <Setter Property="Foreground" Value="#FFFFFF"/>
            <Setter Property="FontWeight" Value="Bold"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="7">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#22C55E"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="bd" Property="Background" Value="#15803D"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
    </Window.Resources>

    <Border Background="#0F172A" BorderBrush="#3FA0ED" BorderThickness="1.5" CornerRadius="12" Padding="22">
        <StackPanel>
            <StackPanel Orientation="Horizontal" Margin="0,0,0,10">
                <Border Background="#1E293B" BorderBrush="#F59E0B" BorderThickness="1" CornerRadius="6" Padding="8,3" Margin="0,0,10,0">
                    <TextBlock Text="PERMISSION" Foreground="#F59E0B" FontSize="10.5" FontWeight="Bold"/>
                </Border>
                <TextBlock x:Name="ModTitle" Text="Confirm Action" Foreground="#F8FAFC" FontSize="16" FontWeight="Bold" VerticalAlignment="Center" TextWrapping="Wrap" MaxWidth="390"/>
            </StackPanel>

            <Border Background="#111827" BorderBrush="#1F2937" BorderThickness="1" CornerRadius="8" Padding="14" Margin="0,4,0,14">
                <StackPanel>
                    <TextBlock x:Name="ModDetails" Text="Details" Foreground="#E2E8F0" FontSize="13" TextWrapping="Wrap"/>
                    <TextBlock x:Name="ModReversible" Text="Reversible: Yes" Foreground="#4ADE80" FontSize="11.5" FontWeight="SemiBold" Margin="0,10,0,0" TextWrapping="Wrap"/>
                    <TextBlock x:Name="ModDummyNote" Visibility="Collapsed" Text="[DUMMY MODE ACTIVE] Koi real system change nahi hoga." Foreground="#E879F9" FontSize="11.5" FontWeight="Bold" Margin="0,6,0,0"/>
                </StackPanel>
            </Border>

            <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
                <Button x:Name="BtnNo" Style="{StaticResource ModalNoBtn}" Content="NO - Cancel" Width="122" Height="37" Margin="0,0,10,0"/>
                <Button x:Name="BtnYes" Style="{StaticResource ModalYesBtn}" Content="YES - Allow" Width="132" Height="37"/>
            </StackPanel>
        </StackPanel>
    </Border>
</Window>
'@

# ------------------------------------------------------------------------------
# LOAD WPF MAIN WINDOW & BIND CONTROLS
# ------------------------------------------------------------------------------
$xmlReader = New-Object System.Xml.XmlNodeReader ([xml]$Script:MainXaml)
$Script:Window = [Windows.Markup.XamlReader]::Load($xmlReader)

try {
    $loadedIco = $false
    $entryAsm = [System.Reflection.Assembly]::GetEntryAssembly()
    if ($entryAsm) {
        $resStream = $entryAsm.GetManifestResourceStream("ASAR.ico")
        if ($resStream) {
            $ms = New-Object System.IO.MemoryStream
            $resStream.CopyTo($ms)
            $resStream.Dispose()
            $ms.Position = 0
            $Script:Window.Icon = [System.Windows.Media.Imaging.BitmapFrame]::Create($ms, [System.Windows.Media.Imaging.BitmapCreateOptions]::None, [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad)
            $loadedIco = $true
        }
    }
    if (-not $loadedIco) {
        $icoFile = Join-Path $Script:AppDir "ASAR.ico"
        if (Test-Path $icoFile) {
            $Script:Window.Icon = [System.Windows.Media.Imaging.BitmapFrame]::Create((New-Object System.Uri($icoFile)))
        }
    }
} catch {}

$UI = @{}
foreach ($name in @(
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
)) {
    $UI[$name] = $Script:Window.FindName($name)
}

function Do-UiEvents {
    try {
        $Script:Window.Dispatcher.Invoke([Action]{}, [System.Windows.Threading.DispatcherPriority]::Background)
    } catch {}
}

function Write-AppLog {
    param([string]$Message, [string]$Level = "INFO")
    $ts = Get-Date -Format "HH:mm:ss"
    $line = "[$ts] [$Level] $Message`r`n"
    if ($UI["TxtLog"]) {
        $UI["TxtLog"].AppendText($line)
        $UI["TxtLog"].ScrollToEnd()
    }
    Do-UiEvents
}

function New-Brush {
    param([string]$Hex)
    $conv = New-Object System.Windows.Media.BrushConverter
    return $conv.ConvertFromString($Hex)
}

# ------------------------------------------------------------------------------
# MODERN DARK YES/NO PERMISSION MODAL (WITH SMOOTH HOVER STYLES)
# ------------------------------------------------------------------------------
function Show-PermissionDialog {
    param(
        [string]$Title,
        [string]$Details,
        [string]$Reversible = "Reversible: Yes (Original setting permanently backed up in Vault)"
    )
    $mReader = New-Object System.Xml.XmlNodeReader ([xml]$Script:ModalXaml)
    $dlg = [Windows.Markup.XamlReader]::Load($mReader)
    $dlg.Owner = $Script:Window

    $dlg.FindName("ModTitle").Text = $Title
    $dlg.FindName("ModDetails").Text = $Details
    $dlg.FindName("ModReversible").Text = $Reversible
    if ($DummyMode) {
        $dlg.FindName("ModDummyNote").Visibility = [System.Windows.Visibility]::Visible
    }

    $Script:ModalAnswer = $false
    $btnYes = $dlg.FindName("BtnYes")
    $btnNo  = $dlg.FindName("BtnNo")

    $btnYes.Add_Click({
        param($sender, $e)
        $Script:ModalAnswer = $true
        ([System.Windows.Window]::GetWindow($sender)).Close()
    })
    $btnNo.Add_Click({
        param($sender, $e)
        $Script:ModalAnswer = $false
        ([System.Windows.Window]::GetWindow($sender)).Close()
    })

    $null = $dlg.ShowDialog()
    if (-not $Script:ModalAnswer) {
        Write-AppLog "User chose NO for: $Title (Koi change nahi hua)." "CANCEL"
    }
    return $Script:ModalAnswer
}

# ------------------------------------------------------------------------------
# MULTI-WINDOWS COMPATIBILITY HELPERS (WIN 7 / 8 / 8.1 / 10 / 11)
# ------------------------------------------------------------------------------
function Get-WmiOrCim {
    param([string]$ClassName, [string]$Namespace = "root\cimv2")
    try {
        if (Get-Command Get-CimInstance -ErrorAction SilentlyContinue) {
            return Get-CimInstance -ClassName $ClassName -Namespace $Namespace -ErrorAction Stop
        }
    } catch {}
    try {
        return Get-WmiObject -Class $ClassName -Namespace $Namespace -ErrorAction Stop
    } catch {}
    return $null
}

function Escape-Html {
    param([string]$Text)
    if ([string]::IsNullOrEmpty($Text)) { return "" }
    return $Text.Replace("&","&amp;").Replace("<","&lt;").Replace(">","&gt;").Replace('"',"&quot;").Replace("'","&#39;")
}

function Get-RegValue {
    param([string]$Path, [string]$Name)
    try {
        if (Test-Path $Path) {
            $item = Get-ItemProperty -Path $Path -Name $Name -ErrorAction Stop
            return $item.$Name
        }
    } catch {}
    return $null
}

function Test-RegValueExists {
    param([string]$Path, [string]$Name)
    try {
        if (Test-Path $Path) {
            $item = Get-ItemProperty -Path $Path -ErrorAction Stop
            return ($null -ne $item.PSObject.Properties[$Name])
        }
    } catch {}
    return $false
}

function Export-RegKeySnapshot {
    param([string]$PsRegPath, [string]$TagName)
    if ($DummyMode) { return }
    try {
        $nativePath = $PsRegPath.Replace("HKLM:\","HKLM\").Replace("HKCU:\","HKCU\")
        $safeTag = ($TagName -replace '[^A-Za-z0-9_-]', '_')
        $snapFile = Join-Path $Script:RegBackupDir ("{0}_{1}.reg" -f $safeTag, (Get-Date -Format "yyyyMMdd_HHmmss"))
        reg export "$nativePath" "$snapFile" /y 2>&1 | Out-Null
    } catch {}
}

function Get-OSProfile {
    $os = Get-WmiOrCim "Win32_OperatingSystem"
    $verStr = if ($os.Version) { $os.Version } else { "10.0.22621" }
    $build  = if ($os.BuildNumber) { [int]$os.BuildNumber } else { 0 }
    $caption = if ($os.Caption) { $os.Caption.Trim() } else { "Windows" }
    $arch = if ([Environment]::Is64BitOperatingSystem) { "x64" } else { "x86" }

    $family = "Unknown"
    if ($verStr -like "6.1*") { $family = "Win7" }
    elseif ($verStr -like "6.2*") { $family = "Win8" }
    elseif ($verStr -like "6.3*") { $family = "Win81" }
    elseif ($verStr -like "10.0*" -and $build -ge 22000) { $family = "Win11" }
    elseif ($verStr -like "10.0*") { $family = "Win10" }

    $hasWinget = $false
    if ($family -in @("Win10","Win11")) {
        if (Get-Command winget -ErrorAction SilentlyContinue) { $hasWinget = $true }
    }

    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

    return [PSCustomObject]@{
        Caption    = $caption; Version = $verStr; Build = $build; Arch = $arch
        Family     = $family; HasWinget = $hasWinget; IsAdmin = $isAdmin
        TotalMemKB = $os.TotalVisibleMemorySize; FreeMemKB = $os.FreePhysicalMemory
    }
}

$Script:OSInfo = Get-OSProfile

# ------------------------------------------------------------------------------
# PERMANENT DUAL-SAVED BACKUP VAULT (AUTO-RECOVERS FROM MIRROR IF NEEDED)
# ------------------------------------------------------------------------------
function Load-SuiteState {
    $defaultObj = @{
        Version = $Script:AppVersion
        OSProfile = $Script:OSInfo.Family
        RestorePointCreated = $false
        RestorePointDate = ""
        Tweaks = @{}
        Apps = @{}
    }
    $sourcePath = $null
    if (Test-Path $Script:StateFile) { $sourcePath = $Script:StateFile }
    elseif (Test-Path $Script:MirrorFile) { $sourcePath = $Script:MirrorFile }
    elseif ((-not $DummyMode) -and (Test-Path $Script:LegacyState)) { $sourcePath = $Script:LegacyState }

    if ($sourcePath) {
        try {
            $raw = Get-Content -Path $sourcePath -Raw -ErrorAction Stop
            if (-not [string]::IsNullOrWhiteSpace($raw)) {
                $parsed = $raw | ConvertFrom-Json
                $state = @{
                    Version = if ($parsed.Version) { $parsed.Version } else { $Script:AppVersion }
                    OSProfile = if ($parsed.OSProfile) { $parsed.OSProfile } else { $Script:OSInfo.Family }
                    RestorePointCreated = [bool]$parsed.RestorePointCreated
                    RestorePointDate = [string]$parsed.RestorePointDate
                    Tweaks = @{}
                    Apps = @{}
                }
                if ($parsed.Tweaks) {
                    foreach ($p in $parsed.Tweaks.PSObject.Properties) {
                        $v = $p.Value
                        $state.Tweaks[$p.Name] = @{
                            Applied = [bool]$v.Applied
                            AppliedAt = [string]$v.AppliedAt
                            ExistedOriginally = [bool]$v.ExistedOriginally
                            OriginalValue = $v.OriginalValue
                            OriginalType = [string]$v.OriginalType
                            ExtraBackup = $v.ExtraBackup
                        }
                    }
                }
                if ($parsed.Apps) {
                    foreach ($p in $parsed.Apps.PSObject.Properties) {
                        $v = $p.Value
                        $state.Apps[$p.Name] = @{
                            InstalledByTool = [bool]$v.InstalledByTool
                            InstalledAt = [string]$v.InstalledAt
                            Method = [string]$v.Method
                            WingetId = [string]$v.WingetId
                        }
                    }
                }
                return $state
            }
        } catch {}
    }
    return $defaultObj
}

function Save-SuiteState {
    param($State)
    try {
        $json = $State | ConvertTo-Json -Depth 10
        $json | Out-File -FilePath $Script:StateFile -Encoding UTF8 -Force
        $json | Out-File -FilePath $Script:MirrorFile -Encoding UTF8 -Force
        Update-VaultBadge
    } catch {
        Write-AppLog "Vault save warning: $($_.Exception.Message)" "WARN"
    }
}

$Script:State = Load-SuiteState

# ------------------------------------------------------------------------------
# CATALOG 1: 16 COMPLETE GAMING & OS TWEAKS (ALL REVERSIBLE MONTHS LATER)
# ------------------------------------------------------------------------------
$Script:TweakCatalog = @(
    @{
        Id = "T01_UltimatePower"; Name = "Enable Ultimate Performance Power Plan"; Category = "Power & CPU"
        SupportedOS = @("Win10","Win11"); Type = "UltimatePower"
        Desc = "Windows ka hidden Ultimate Performance power scheme unlock & activate karta hai (original Power Plan GUID backup hota hai)."
    },
    @{
        Id = "T02_MouseAccel"; Name = "Disable Mouse Pointer Precision (Raw Input)"; Category = "Input Latency"
        SupportedOS = @("Win7","Win8","Win81","Win10","Win11"); Type = "RegMulti"
        RegPath = "HKCU:\Control Panel\Mouse"
        Keys = @(
            @{ Name = "MouseSpeed"; Value = "0"; RegType = "String" },
            @{ Name = "MouseThreshold1"; Value = "0"; RegType = "String" },
            @{ Name = "MouseThreshold2"; Value = "0"; RegType = "String" }
        )
        Desc = "Enhance Pointer Precision OFF karta hai taaki competitive FPS aim 100% consistent rahe."
    },
    @{
        Id = "T03_GameMode"; Name = "Enable Windows Game Mode"; Category = "Windows Gaming"
        SupportedOS = @("Win10","Win11"); Type = "RegSingle"
        RegPath = "HKCU:\Software\Microsoft\GameBar"; RegName = "AutoGameModeEnabled"; RegType = "DWord"; TargetValue = 1
        Desc = "Gaming ke waqt background Windows updates aur background tasks limit karta hai."
    },
    @{
        Id = "T04_HAGS"; Name = "Enable HAGS (Hardware-Accelerated GPU Scheduling)"; Category = "Graphics & Latency"
        SupportedOS = @("Win10","Win11"); MinBuild = 19041; Type = "RegSingle"
        RegPath = "HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers"; RegName = "HwSchMode"; RegType = "DWord"; TargetValue = 2
        Desc = "Modern RTX/RX GPUs aur DLSS Frame Generation ke liye ON hona zaroori hai (Reboot needed)."
    },
    @{
        Id = "T05_MPO"; Name = "Disable MPO (Multi-Plane Overlay - OverlayTestMode=5)"; Category = "Graphics & Latency"
        SupportedOS = @("Win10","Win11"); Type = "RegSingle"
        RegPath = "HKLM:\SOFTWARE\Microsoft\Windows\Dwm"; RegName = "OverlayTestMode"; RegType = "DWord"; TargetValue = 5
        Desc = "Alt+Tab FPS drops, black screen flicker aur Discord/browser stutter rokta hai (Reboot needed)."
    },
    @{
        Id = "T06_WindowedOpt"; Name = "Enable Optimizations for Windowed Games"; Category = "Graphics & Latency"
        SupportedOS = @("Win11"); Type = "WindowedOpt"
        RegPath = "HKCU:\Software\Microsoft\DirectX\UserGpuPreferences"; RegName = "DirectXUserGlobalSettings"
        Desc = "DX10/DX11 borderless games mein Flip Model enable karke input latency kam karta hai (Win11)."
    },
    @{
        Id = "T07_GameDVR"; Name = "Disable Xbox Game DVR / Background Capture"; Category = "Windows Gaming"
        SupportedOS = @("Win10","Win11"); Type = "RegMulti"
        RegPath = "HKCU:\System\GameConfigStore"
        Keys = @( @{ Name = "GameDVR_Enabled"; Value = 0; RegType = "DWord" } )
        ExtraReg = @{ Path = "HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR"; Name = "AppCaptureEnabled"; Value = 0; RegType = "DWord" }
        Desc = "Background screen recording overhead band karke 1% low FPS improve karta hai."
    },
    @{
        Id = "T08_PCIeASPM"; Name = "Disable PCIe Link State Power Management (ASPM Off)"; Category = "Power & Stability"
        SupportedOS = @("Win7","Win8","Win81","Win10","Win11"); Type = "PowerCfg"
        SubGroup = "SUB_PCIEXPRESS"; Setting = "ASPM"; TargetValue = 0
        Desc = "GPU aur NVMe SSD ko PCIe power-saving sleep se rokta hai (stutter/disconnect fix)."
    },
    @{
        Id = "T09_UsbSuspend"; Name = "Disable USB Selective Suspend"; Category = "Power & Latency"
        SupportedOS = @("Win7","Win8","Win81","Win10","Win11"); Type = "PowerCfg"
        SubGroup = "2a737441-1930-4402-8d77-b2bebba308a3"; Setting = "48e6b7a6-50f5-4782-a5d4-53bb8f07e226"; TargetValue = 0
        Desc = "High-polling gaming mouse (1000-8000Hz) aur USB headset micro-disconnects rokta hai."
    },
    @{
        Id = "T10_CpuMaxState"; Name = "Set Processor Maximum State to 100% (AC Power)"; Category = "Power & CPU"
        SupportedOS = @("Win7","Win8","Win81","Win10","Win11"); Type = "PowerCfg"
        SubGroup = "SUB_PROCESSOR"; Setting = "PROCTHROTTLEMAX"; TargetValue = 100
        Desc = "Ensure karta hai ki CPU Turbo Boost 100% se kam par capped na ho."
    },
    @{
        Id = "T11_NativeTimer"; Name = "Use Native TSC Timer (Disable Forced HPET in BCD)"; Category = "DPC Latency"
        SupportedOS = @("Win7","Win8","Win81","Win10","Win11"); Type = "BcdHpet"
        Desc = "Forced 'useplatformclock Yes' ko hata kar lowest DPC latency wala native TSC timer restore karta hai."
    },
    @{
        Id = "T12_NetThrottling"; Name = "Disable Multimedia Network Throttling Index"; Category = "Network Latency"
        SupportedOS = @("Win7","Win8","Win81","Win10","Win11"); Type = "RegSingle"
        RegPath = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile"; RegName = "NetworkThrottlingIndex"; RegType = "DWord"; TargetValue = -1; TargetHex = "0xffffffff"
        Desc = "Gaming network packets par Windows multimedia throttling band karta hai."
    },
    @{
        Id = "T13_MMCSSGames"; Name = "Set MMCSS Games GPU & Scheduling Priority (High)"; Category = "CPU/GPU Scheduling"
        SupportedOS = @("Win7","Win8","Win81","Win10","Win11"); Type = "RegMulti"
        RegPath = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games"
        Keys = @(
            @{ Name = "GPU Priority"; Value = 8; RegType = "DWord" },
            @{ Name = "Priority"; Value = 6; RegType = "DWord" },
            @{ Name = "Scheduling Category"; Value = "High"; RegType = "String" }
        )
        Desc = "Windows Multimedia Class Scheduler mein games ko High CPU/GPU priority deta hai."
    },
    @{
        Id = "T14_FastStartup"; Name = "Disable Windows Fast Startup (Clean Cold Boot)"; Category = "Kernel & Driver Stability"
        SupportedOS = @("Win8","Win81","Win10","Win11"); Type = "RegSingle"
        RegPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power"; RegName = "HiberbootEnabled"; RegType = "DWord"; TargetValue = 0
        Desc = "Har shutdown par clean kernel & driver/LAN boot ensure karta hai (stale hardware bugs rokta hai)."
    },
    @{
        Id = "T15_Hibernation"; Name = "Disable Hibernation (Free SSD Space & Reduce NVMe Wear)"; Category = "Storage"
        SupportedOS = @("Win7","Win8","Win81","Win10","Win11"); Type = "Hibernate"
        Desc = "Desktop gaming PCs par hiberfil.sys hata kar kai GB SSD space free karta hai."
    },
    @{
        Id = "T16_CrossDevice"; Name = "Disable Cross-Device Resume Background Policy"; Category = "Debloat"
        SupportedOS = @("Win10","Win11"); Type = "RegMulti"
        RegPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System"
        Keys = @( @{ Name = "EnableCdp"; Value = 0; RegType = "DWord" } )
        ExtraReg = @{ Path = "HKCU:\Software\Microsoft\Windows\CurrentVersion\CrossDeviceResume\Configuration"; Name = "IsResumeAllowed"; Value = 0; RegType = "DWord" }
        Desc = "Background CrossDeviceResume aur mobile sync overhead ko policy level par band karta hai."
    }
)

# ------------------------------------------------------------------------------
# CATALOG 2: STRICTLY CORE GAMING RUNTIMES ONLY (ZERO FALTU APPS / ZERO BLOAT)
# ------------------------------------------------------------------------------
$Script:SoftwareCatalog = @(
    @{
        Id = "SW01_VCRedistX64"; Name = "Microsoft Visual C++ 2015-2022 Redistributable (x64)"; Category = "Core Gaming Runtime"
        SupportedOS = @("Win7","Win8","Win81","Win10","Win11"); WingetId = "Microsoft.VCRedist.2015+.x64"
        UrlWin1011 = "https://aka.ms/vs/17/release/vc_redist.x64.exe"; UrlLegacy = "https://aka.ms/vs/17/release/vc_redist.x64.exe"
        Detector = "VC64"
        Desc = "64-bit modern games aur anti-cheats ke liye mandatory C++ runtime DLLs."
    },
    @{
        Id = "SW02_VCRedistX86"; Name = "Microsoft Visual C++ 2015-2022 Redistributable (x86)"; Category = "Core Gaming Runtime"
        SupportedOS = @("Win7","Win8","Win81","Win10","Win11"); WingetId = "Microsoft.VCRedist.2015+.x86"
        UrlWin1011 = "https://aka.ms/vs/17/release/vc_redist.x86.exe"; UrlLegacy = "https://aka.ms/vs/17/release/vc_redist.x86.exe"
        Detector = "VC86"
        Desc = "32-bit game launchers (Steam, Riot, older games) ke liye zaroori C++ runtime."
    },
    @{
        Id = "SW03_DirectX"; Name = "DirectX End-User Runtime (Legacy DX9/10/11 DLLs)"; Category = "Core Gaming Runtime"
        SupportedOS = @("Win7","Win8","Win81","Win10","Win11"); WingetId = "Microsoft.DirectX"
        UrlWin1011 = "https://www.microsoft.com/en-us/download/details.aspx?id=35"; UrlLegacy = "https://www.microsoft.com/en-us/download/details.aspx?id=35"
        Detector = "DirectX"
        Desc = "Missing d3dx9_43.dll / xinput1_3.dll game launch errors ko fix karta hai."
    },
    @{
        Id = "SW04_DotNetDesktop"; Name = "Microsoft .NET Desktop Runtime (8.0+ x64)"; Category = "Core System Runtime"
        SupportedOS = @("Win10","Win11"); WingetId = "Microsoft.DotNet.DesktopRuntime.8"
        UrlWin1011 = "https://dotnet.microsoft.com/en-us/download/dotnet/8.0"; UrlLegacy = "https://dotnet.microsoft.com/en-us/download/dotnet/6.0"
        Detector = "DotNet8Plus"
        Desc = "Modern Windows 10/11 game tools aur utilities chalane ke liye zaroori runtime."
    },
    @{
        Id = "SW05_WebView2"; Name = "Microsoft Edge WebView2 Runtime"; Category = "Core System Runtime"
        SupportedOS = @("Win10","Win11"); WingetId = "Microsoft.EdgeWebView2Runtime"
        UrlWin1011 = "https://developer.microsoft.com/en-us/microsoft-edge/webview2/"; UrlLegacy = "https://developer.microsoft.com/en-us/microsoft-edge/webview2/"
        Detector = "WebView2"
        Desc = "WhatsApp, game launchers aur modern apps ke liye zaroori (Edge browser ke bina bhi chalta hai)."
    }
)

# ------------------------------------------------------------------------------
# ACCURATE ZERO-FALSE-WARN DETECTION ENGINE (RUNTIMES + TWEAKS)
# ------------------------------------------------------------------------------
function Test-OSCompatible {
    param($Item)
    if ($Item.SupportedOS -notcontains $Script:OSInfo.Family) { return $false }
    if ($Item.MinBuild -and $Script:OSInfo.Build -lt $Item.MinBuild) { return $false }
    return $true
}

function Get-InstalledSoftwareNames {
    $names = New-Object System.Collections.Generic.List[string]
    foreach ($p in @(
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*"
    )) {
        try {
            $items = Get-ItemProperty $p -ErrorAction SilentlyContinue
            foreach ($i in $items) {
                if ($i.DisplayName) { $names.Add([string]$i.DisplayName) }
            }
        } catch {}
    }
    return $names
}

function Test-SoftwareInstalled {
    param($Sw, $InstalledNames)
    if ($DummyMode -and $Script:State.Apps.ContainsKey($Sw.Id)) {
        return [bool]$Script:State.Apps[$Sw.Id].InstalledByTool
    }
    switch ($Sw.Detector) {
        "VC64" {
            $r1 = Get-RegValue "HKLM:\SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64" "Installed"
            $r2 = Get-RegValue "HKLM:\SOFTWARE\WOW6432Node\Microsoft\VisualStudio\14.0\VC\Runtimes\x64" "Installed"
            if ($r1 -eq 1 -or $r2 -eq 1) { return $true }
            if (Test-Path "$env:SystemRoot\System32\vcruntime140_1.dll") { return $true }
            foreach ($n in $InstalledNames) { if ($n -match "Visual C\+\+.*(2015|2017|2019|2022|2026).*x64") { return $true } }
            return $false
        }
        "VC86" {
            $r1 = Get-RegValue "HKLM:\SOFTWARE\WOW6432Node\Microsoft\VisualStudio\14.0\VC\Runtimes\x86" "Installed"
            $r2 = Get-RegValue "HKLM:\SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x86" "Installed"
            if ($r1 -eq 1 -or $r2 -eq 1) { return $true }
            if ((Test-Path "$env:SystemRoot\SysWOW64\vcruntime140.dll") -or ((-not [Environment]::Is64BitOperatingSystem) -and (Test-Path "$env:SystemRoot\System32\vcruntime140.dll"))) { return $true }
            foreach ($n in $InstalledNames) { if ($n -match "Visual C\+\+.*(2015|2017|2019|2022|2026).*x86") { return $true } }
            return $false
        }
        "DirectX" {
            if ((Test-Path "$env:SystemRoot\System32\d3dx9_43.dll") -or (Test-Path "$env:SystemRoot\SysWOW64\d3dx9_43.dll") -or (Test-Path "$env:SystemRoot\System32\xinput1_3.dll") -or (Test-Path "$env:SystemRoot\SysWOW64\xinput1_3.dll")) {
                return $true
            }
            return $false
        }
        "DotNet8Plus" {
            $dnDir = "$env:ProgramFiles\dotnet\shared\Microsoft.WindowsDesktop.App"
            if (Test-Path $dnDir) {
                $vers = @(Get-ChildItem -Path $dnDir -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match "^(8|9|10|11)\." })
                if ($vers.Count -gt 0) { return $true }
            }
            foreach ($n in $InstalledNames) { if ($n -match "Windows Desktop Runtime - (8|9|10|11)\.") { return $true } }
            return $false
        }
        "WebView2" {
            foreach ($k in @(
                "HKLM:\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}",
                "HKLM:\SOFTWARE\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}",
                "HKCU:\Software\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}"
            )) {
                $pv = Get-RegValue $k "pv"
                if (-not [string]::IsNullOrWhiteSpace([string]$pv) -and [string]$pv -ne "0.0.0.0") { return $true }
            }
            foreach ($n in $InstalledNames) { if ($n -match "Edge WebView2 Runtime") { return $true } }
            return $false
        }
    }
    return $false
}

function Get-PowerCfgAcValue {
    param([string]$SubGroup, [string]$Setting)
    try {
        $out = (powercfg /query SCHEME_CURRENT $SubGroup $Setting) -join "`n"
        if ($out -match "Current AC Power Setting Index:\s+0x([0-9a-fA-F]+)") {
            return [Convert]::ToInt32($Matches[1], 16)
        }
    } catch {}
    return $null
}

function Get-ActivePowerSchemeInfo {
    $line = (powercfg /getactivescheme) -join " "
    $guid = ""; $name = $line
    if ($line -match "([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})") { $guid = $Matches[1] }
    if ($line -match "\((.+)\)") { $name = $Matches[1] }
    return [PSCustomObject]@{ Guid = $guid; Name = $name }
}

function Test-TweakActive {
    param($Tweak)
    if ($DummyMode -and $Script:State.Tweaks.ContainsKey($Tweak.Id)) {
        return [bool]$Script:State.Tweaks[$Tweak.Id].Applied
    }
    switch ($Tweak.Id) {
        "T01_UltimatePower" {
            $p = Get-ActivePowerSchemeInfo
            return ($p.Name -match "Ultimate Performance|High performance|Bitsum")
        }
        "T02_MouseAccel" {
            $ms = Get-RegValue "HKCU:\Control Panel\Mouse" "MouseSpeed"
            return ([string]$ms -eq "0")
        }
        "T03_GameMode" {
            $gm = Get-RegValue "HKCU:\Software\Microsoft\GameBar" "AutoGameModeEnabled"
            return ($null -eq $gm -or $gm -eq 1)
        }
        "T04_HAGS" {
            $hags = Get-RegValue "HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers" "HwSchMode"
            if ($hags -eq 2) { return $true }
            if ($null -eq $hags -and $Script:OSInfo.Family -eq "Win11") { return $true }
            return $false
        }
        "T05_MPO" {
            $mpo = Get-RegValue "HKLM:\SOFTWARE\Microsoft\Windows\Dwm" "OverlayTestMode"
            return ($mpo -eq 5)
        }
        "T06_WindowedOpt" {
            $dx = Get-RegValue "HKCU:\Software\Microsoft\DirectX\UserGpuPreferences" "DirectXUserGlobalSettings"
            if ($dx -and ($dx -match "SwapEffectUpgradeEnable=0")) { return $false }
            return $true
        }
        "T07_GameDVR" {
            $d1 = Get-RegValue "HKCU:\System\GameConfigStore" "GameDVR_Enabled"
            $d2 = Get-RegValue "HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR" "AppCaptureEnabled"
            return (($null -eq $d1 -or $d1 -eq 0) -and ($null -eq $d2 -or $d2 -eq 0))
        }
        "T11_NativeTimer" {
            if (-not $Script:OSInfo.IsAdmin) { return $true }
            $bcd = (bcdedit /enum "{current}") -join "`n"
            return (-not ($bcd -match "useplatformclock\s+Yes"))
        }
        "T12_NetThrottling" {
            $nt = Get-RegValue "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile" "NetworkThrottlingIndex"
            return ($nt -eq -1 -or $nt -eq 4294967295 -or [string]$nt -eq "4294967295")
        }
        "T13_MMCSSGames" {
            $gp = Get-RegValue "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games" "GPU Priority"
            $pr = Get-RegValue "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games" "Priority"
            $sc = Get-RegValue "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games" "Scheduling Category"
            return (($gp -ge 8) -and ($pr -ge 6) -and ($sc -eq "High"))
        }
        "T14_FastStartup" {
            $fs = Get-RegValue "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power" "HiberbootEnabled"
            $hb = Get-RegValue "HKLM:\SYSTEM\CurrentControlSet\Control\Power" "HibernateEnabled"
            return ($fs -eq 0 -or $hb -eq 0)
        }
        "T15_Hibernation" {
            $hb = Get-RegValue "HKLM:\SYSTEM\CurrentControlSet\Control\Power" "HibernateEnabled"
            return ($hb -eq 0 -or (-not (Test-Path "$env:SystemDrive\hiberfil.sys")))
        }
        "T16_CrossDevice" {
            $cdp = Get-RegValue "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" "EnableCdp"
            $res = Get-RegValue "HKCU:\Software\Microsoft\Windows\CurrentVersion\CrossDeviceResume\Configuration" "IsResumeAllowed"
            return ($cdp -eq 0 -and ($null -eq $res -or $res -eq 0))
        }
    }
    if ($Tweak.Type -eq "PowerCfg") {
        return ((Get-PowerCfgAcValue $Tweak.SubGroup $Tweak.Setting) -eq $Tweak.TargetValue)
    }
    return $false
}

function Get-DriverVendorInfo {
    param([string]$PnpId, [string]$DeviceName, [string]$BoardMfr)
    $vendor = "Motherboard / OEM"; $url = ""
    $isLegacy = ($Script:OSInfo.Family -in @("Win7","Win8","Win81"))
    if ($PnpId -match "VEN_10DE" -or $DeviceName -match "NVIDIA") { $vendor = "NVIDIA"; $url = "https://www.nvidia.com/en-in/drivers/" }
    elseif ($PnpId -match "VEN_1002|VEN_1022" -or $DeviceName -match "AMD|Radeon") { $vendor = "AMD"; $url = "https://www.amd.com/en/support/download/drivers.html" }
    elseif ($PnpId -match "VEN_8086" -or $DeviceName -match "Intel") {
        $vendor = "Intel"
        $url = if ($isLegacy) { "https://www.intel.com/content/www/us/en/download-center/home.html" } else { "https://www.intel.com/content/www/us/en/support/detect.html" }
    }
    elseif ($PnpId -match "VEN_10EC" -or $DeviceName -match "Realtek") { $vendor = "Realtek"; $url = "https://www.realtek.com/Download/Index?cate_id=193" }
    elseif ($BoardMfr -match "ASUS") { $vendor = "ASUS Support"; $url = "https://www.asus.com/support/download-center/" }
    elseif ($BoardMfr -match "MSI") { $vendor = "MSI Support"; $url = "https://www.msi.com/support/download" }
    elseif ($BoardMfr -match "Giga") { $vendor = "Gigabyte Support"; $url = "https://www.gigabyte.com/Support" }
    elseif ($BoardMfr -match "ASRock") { $vendor = "ASRock Support"; $url = "https://www.asrock.com/support/" }
    else { $vendor = "Microsoft Catalog"; $url = "https://www.catalog.update.microsoft.com/Home.aspx" }

    $hwQuery = $DeviceName
    if ($PnpId -match "(PCI\\VEN_[0-9A-F]{4}&DEV_[0-9A-F]{4})") { $hwQuery = $Matches[1] }
    elseif ($PnpId -match "(USB\\VID_[0-9A-F]{4}&PID_[0-9A-F]{4})") { $hwQuery = $Matches[1] }
    $catalogUrl = "https://www.catalog.update.microsoft.com/Search.aspx?q=$([Uri]::EscapeDataString($hwQuery))"
    return [PSCustomObject]@{ Vendor = $vendor; VendorUrl = $url; CatalogUrl = $catalogUrl; HardwareId = $hwQuery }
}

# ------------------------------------------------------------------------------
# DYNAMIC MODERN UI COMPONENT BUILDERS (EVERY BUTTON USES FULL HOVER STYLE)
# ------------------------------------------------------------------------------
function New-PillBadge {
    param([string]$Text, [string]$BgHex, [string]$FgHex, [string]$BorderHex)
    $b = New-Object System.Windows.Controls.Border
    $b.Background = New-Brush $BgHex
    $b.BorderBrush = New-Brush $BorderHex
    $b.BorderThickness = New-Object System.Windows.Thickness(1)
    $b.CornerRadius = New-Object System.Windows.CornerRadius(10)
    $b.Padding = New-Object System.Windows.Thickness(9,2,9,2)
    $b.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
    $b.Margin = New-Object System.Windows.Thickness(0,0,8,0)
    $tb = New-Object System.Windows.Controls.TextBlock
    $tb.Text = $Text
    $tb.Foreground = New-Brush $FgHex
    $tb.FontSize = 10.5
    $tb.FontWeight = [System.Windows.FontWeights]::Bold
    $b.Child = $tb
    return $b
}

function New-StyledButton {
    param([string]$Text, [string]$StyleKey = "PrimaryBtn")
    $btn = New-Object System.Windows.Controls.Button
    $btn.Content = $Text
    $btn.Style = $Script:Window.FindResource($StyleKey)
    $btn.Margin = New-Object System.Windows.Thickness(6,0,0,0)
    $btn.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
    return $btn
}

function New-CardShell {
    param([string]$BorderHex = "#1F2937", [string]$BgHex = "#111827")
    $bd = New-Object System.Windows.Controls.Border
    $bd.Background = New-Brush $BgHex
    $bd.BorderBrush = New-Brush $BorderHex
    $bd.BorderThickness = New-Object System.Windows.Thickness(1)
    $bd.CornerRadius = New-Object System.Windows.CornerRadius(9)
    $bd.Padding = New-Object System.Windows.Thickness(14,11,14,11)
    $bd.Margin = New-Object System.Windows.Thickness(0,0,0,8)
    return $bd
}

# ------------------------------------------------------------------------------
# STEP 0: MANDATORY + MANUAL WINDOWS SYSTEM RESTORE POINT ENGINE & PC RESTART
# ------------------------------------------------------------------------------
function Invoke-CreateSystemRestorePoint {
    param(
        [switch]$FromMandatoryGate,
        [string]$TargetAction = "System Edit"
    )
    if ($FromMandatoryGate) {
        $title = "Step 0 Mandatory: Create Restore Point First"
        $msg = "Aap '$TargetAction' karne ja rahe hain.`n`nKisi bhi system edit se pehle Windows System Restore Point banana mandatory hai. Pehle YES par click karke Restore Point banayein - NO karne par koi bhi edit allow nahi hoga."
    } else {
        $title = "Create Windows System Restore Point (Manual)"
        $msg = "Name: Ringer_Studio_Backup`n`nWindows System Restore Point abhi create kiya jayega. (Iske alawa humara Permanent Dual-Vault bhi har edit ko alag se backup karta hai)."
    }

    if (-not (Show-PermissionDialog $title $msg "Mandatory Safety Snapshot (Windows System Restore)")) { return $false }

    if ($DummyMode) {
        $Script:State.RestorePointCreated = $true
        $Script:State.RestorePointDate = (Get-Date).ToString("yyyy-MM-dd HH:mm")
        Save-SuiteState $Script:State
        Update-RestorePointBanner
        Write-AppLog "[DUMMY] System Restore Point 'Ringer_Studio_Backup' created successfully." "SUCCESS"
        return $true
    }

    Write-AppLog "Creating Windows System Restore Point 'Ringer_Studio_Backup' (15-30 sec)..." "BACKUP"
    $createdOk = $false
    $lastErr = ""
    try {
        Enable-ComputerRestore -Drive "$env:SystemDrive\" -ErrorAction SilentlyContinue
        $srPath = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore"
        if (Test-Path $srPath) {
            New-ItemProperty -Path $srPath -Name "SystemRestorePointCreationFrequency" -Value 0 -PropertyType DWord -Force -ErrorAction SilentlyContinue | Out-Null
        }
        Checkpoint-Computer -Description "Ringer_Studio_Backup" -RestorePointType "MODIFY_SETTINGS" -ErrorAction Stop
        $createdOk = $true
    } catch {
        $lastErr = $_.Exception.Message
    }

    # Reliable WMI Fallback across Win 7 / 8 / 10 / 11 if Checkpoint-Computer fails
    if (-not $createdOk) {
        try {
            $srClass = [wmiclass]"\\.\root\default:SystemRestore"
            $ret = $srClass.CreateRestorePoint("Ringer_Studio_Backup", 12, 100)
            if ($ret.ReturnValue -eq 0) { $createdOk = $true }
            else { $lastErr = "WMI SystemRestore ReturnCode: $($ret.ReturnValue)" }
        } catch {
            if (-not $lastErr) { $lastErr = $_.Exception.Message }
        }
    }

    if ($createdOk) {
        $Script:State.RestorePointCreated = $true
        $Script:State.RestorePointDate = (Get-Date).ToString("yyyy-MM-dd HH:mm")
        Save-SuiteState $Script:State
        Update-RestorePointBanner
        Write-AppLog "Windows System Restore Point 'Ringer_Studio_Backup' created successfully!" "SUCCESS"
        return $true
    } else {
        Write-AppLog "Restore Point create nahi ho paya (Admin rights ya System Protection ON check karein): $lastErr" "ERROR"
        return $false
    }
}

function Assert-RestorePointReady {
    param([string]$ActionLabel = "System Edit")
    if ($Script:State.RestorePointCreated) { return $true }
    $ok = Invoke-CreateSystemRestorePoint -FromMandatoryGate -TargetAction $ActionLabel
    if (-not $ok) {
        Write-AppLog "BLOCKED: '$ActionLabel' cancel kiya gaya. Pehle Restore Point popup par YES hona mandatory hai." "BLOCK"
        return $false
    }
    return $true
}

function Invoke-RestartPC {
    $msg = "Aapka PC 5 seconds mein restart ho jayega.`n`nKripya apne sabhi open games, browsers aur files save kar lein. YES par click karte hi Windows restart shuru hoga."
    if (-not (Show-PermissionDialog "Restart PC Now?" $msg "Windows Clean Reboot (5 Second Countdown)")) { return }

    if ($DummyMode) {
        Write-AppLog "[DUMMY] PC Restart command simulated (shutdown /r /t 5) - Real PC restart nahi hoga." "DUMMY"
        return
    }
    Write-AppLog "Triggering clean Windows PC Restart in 5 seconds..." "SYSTEM"
    try {
        Start-Process -FilePath "shutdown.exe" -ArgumentList '/r /t 5 /c "Restarting PC via Ringer Studio feat. Aaditya, Siddharth and Ruke"' -NoNewWindow
    } catch {
        Write-AppLog "Restart trigger error: $($_.Exception.Message)" "ERROR"
    }
}

function Update-RestorePointBanner {
    if ($Script:State.RestorePointCreated) {
        $UI["BadgeRestoreOk"].Visibility = [System.Windows.Visibility]::Visible
        $UI["TxtRestoreBannerSub"].Text = "Last Restore Point Created: $($Script:State.RestorePointDate) | Permanent Dual-Vault Backup Active."
        $UI["BtnBannerRestore"].Content = "Create New Restore Point"
    } else {
        $UI["BadgeRestoreOk"].Visibility = [System.Windows.Visibility]::Collapsed
    }
}

# ------------------------------------------------------------------------------
# PHASE 1: COMPLETE A-TO-Z GAMING AUDIT (ALL ORIGINAL CHECKS + DEEP DRIVERS)
# ------------------------------------------------------------------------------
function Add-AuditResult {
    param([string]$Category, [string]$Check, [string]$Value, [string]$Status, [string]$Advice)
    switch ($Status) {
        "PASS" { $Script:PassCount++ }
        "WARN" { $Script:WarnCount++ }
        "FAIL" { $Script:FailCount++ }
        "INFO" { $Script:InfoCount++ }
    }
    $Script:AuditResults.Add([PSCustomObject]@{
        Category = $Category; Check = $Check; Value = $Value; Status = $Status; Advice = $Advice
    })
}

function Set-ScanProgress {
    param([int]$Pct, [string]$StepText)
    $UI["PbScan"].Value = $Pct
    $UI["TxtScanStep"].Text = $StepText
    Do-UiEvents
}

function Export-HtmlAuditReport {
    $scoreColor = if ($Script:AuditScore -ge 85) { "#22c55e" } elseif ($Script:AuditScore -ge 65) { "#f59e0b" } else { "#ef4444" }
    $ts = Get-Date -Format "dd MMM yyyy, hh:mm tt"
    $rows = ""
    foreach ($r in $Script:AuditResults) {
        $bc = $r.Status.ToLower()
        $rows += "<tr><td class='cat'>$(Escape-Html $r.Category)</td><td class='chk'>$(Escape-Html $r.Check)</td><td class='val'>$(Escape-Html $r.Value)</td><td><span class='badge $bc'>$($r.Status)</span></td><td class='adv'>$(Escape-Html $r.Advice)</td></tr>`n"
    }
    $html = @"
<!DOCTYPE html>
<html lang="en"><head><meta charset="UTF-8"><title>Ringer Studio feat. Aaditya, Siddharth and Ruke - Deep Gaming Audit</title>
<style>
body{background:#080c14;color:#e2e8f0;font-family:'Segoe UI',sans-serif;padding:26px;margin:0}
.wrap{max-width:1280px;margin:0 auto}
.hdr{display:flex;justify-content:space-between;align-items:center;background:#111827;border:1px solid #1f2937;border-radius:14px;padding:22px 28px;margin-bottom:20px}
.hdr h1{margin:0;font-size:24px;color:#3fa0ed}
.hdr p{margin:6px 0 0;color:#94a3b8;font-size:13px}
.score{border:2px solid $scoreColor;border-radius:12px;padding:12px 24px;text-align:center}
.score .n{font-size:34px;font-weight:800;color:$scoreColor}
table{width:100%;border-collapse:collapse;background:#111827;border:1px solid #1f2937;border-radius:12px;overflow:hidden}
th{background:#161f33;color:#94a3b8;text-align:left;padding:12px 14px;font-size:12px;text-transform:uppercase}
td{padding:11px 14px;border-top:1px solid #1f2937;font-size:13px}
.cat{color:#c084fc;font-weight:600}.chk{color:#f8fafc;font-weight:600}.val{font-family:Consolas,monospace;color:#cbd5e1}.adv{color:#94a3b8}
.badge{padding:3px 9px;border-radius:999px;font-size:11px;font-weight:700}
.pass{background:rgba(34,197,94,.15);color:#4ade80}.warn{background:rgba(245,158,11,.15);color:#fbbf24}.fail{background:rgba(239,68,68,.15);color:#f87171}.info{background:rgba(63,160,237,.15);color:#3fa0ed}
</style></head><body><div class="wrap">
<div class="hdr"><div><h1>Ringer Studio feat. Aaditya, Siddharth and Ruke (v5.2 PRO) - Deep Gaming Audit</h1><p>Generated: $ts | OS: $($Script:OSInfo.Caption) ($($Script:OSInfo.Family)) | Host: $env:COMPUTERNAME</p></div>
<div class="score"><div class="n">$($Script:AuditScore)/100</div><div style="font-size:11px;color:#94a3b8">GAMING READINESS</div></div></div>
<table><thead><tr><th>Category</th><th>Check</th><th>Detected Value</th><th>Status</th><th>Engineering Note</th></tr></thead><tbody>$rows</tbody></table>
</div></body></html>
"@
    $desktop = [Environment]::GetFolderPath("Desktop")
    $outFile = if ($DummyMode) { Join-Path $env:TEMP "Ringer_Studio_DummyReport.html" } else { Join-Path $desktop "Ringer_Studio_Audit_Report.html" }
    $html | Out-File -FilePath $outFile -Encoding UTF8 -Force
    $Script:LastReportPath = $outFile
    return $outFile
}

function Test-ScanStopped {
    Do-UiEvents
    if ($Script:CancelScan) { throw "SCAN_CANCELLED" }
}

function Render-ManualScanWelcome {
    $panel = $UI["AuditListPanel"]
    $panel.Children.Clear()
    $card = New-CardShell "#3FA0ED" "#0D172A"
    $sp = New-Object System.Windows.Controls.StackPanel
    $t1 = New-Object System.Windows.Controls.TextBlock
    $t1.Text = "Manual Deep Scan Mode Active - Ringer Studio feat. Aaditya, Siddharth and Ruke"
    $t1.Foreground = New-Brush "#F8FAFC"; $t1.FontWeight = [System.Windows.FontWeights]::Bold; $t1.FontSize = 14
    $t2 = New-Object System.Windows.Controls.TextBlock
    $t2.Text = "Auto-run scan band kar diya gaya hai. Jab aap chahein upar 'Start Scan' button par click karke Full A-to-Z Deep Audit shuru kar sakte hain, beech mein 'Stop Scan' se rok sakte hain, ya 'Restart Scan' se dobara 0% se chala sakte hain."
    $t2.Foreground = New-Brush "#CBD5E1"; $t2.FontSize = 12.5; $t2.TextWrapping = "Wrap"; $t2.Margin = New-Object System.Windows.Thickness(0,6,0,0)
    $sp.Children.Add($t1) | Out-Null; $sp.Children.Add($t2) | Out-Null
    $card.Child = $sp
    $panel.Children.Add($card) | Out-Null
}

function Invoke-DeepAnalysis {
    if ($Script:IsScanning) {
        Write-AppLog "Scan pehle se chal raha hai. Rokne ke liye 'Stop Scan' ya dobara chalane ke liye 'Restart Scan' click karein." "INFO"
        return
    }
    $Script:IsScanning = $true
    $Script:CancelScan = $false
    $UI["BtnStartScan"].IsEnabled = $false
    $UI["BtnStopScan"].IsEnabled = $true
    $Script:AuditResults.Clear()
    $Script:ProblemDrivers.Clear()
    $Script:PassCount = 0; $Script:WarnCount = 0; $Script:FailCount = 0; $Script:InfoCount = 0

    Write-AppLog "Starting Full A-to-Z Gaming & System Audit (100% Read-Only)..." "SCAN"
    try {

        Test-ScanStopped
    # [1/9] OS & Compatibility
    Set-ScanProgress 10 "[1/9] Detecting Windows Version & Multi-OS Guard..."
    Add-AuditResult "OS Profile" "Operating System" "$($Script:OSInfo.Caption) | Build $($Script:OSInfo.Build) ($($Script:OSInfo.Arch)) | Guard: $($Script:OSInfo.Family)" "INFO" "Sirf $($Script:OSInfo.Family) compatible tweaks aur installers allow honge."

        Test-ScanStopped
    # [2/9] Hardware, BIOS, RAM, GPU, Anti-Cheat
    Set-ScanProgress 22 "[2/9] Scanning CPU, Motherboard/BIOS, RAM XMP, GPU VRAM & Anti-Cheat..."
    $cpu = Get-WmiOrCim "Win32_Processor" | Select-Object -First 1
    $cpuShort = if ($cpu) { "$($cpu.Name.Trim()) ($($cpu.NumberOfCores)C/$($cpu.NumberOfLogicalProcessors)T)" } else { "Unknown CPU" }
    Add-AuditResult "Hardware & BIOS" "Processor (CPU)" $cpuShort "INFO" "Max Base Clock: $($cpu.MaxClockSpeed) MHz."

    $board = Get-WmiOrCim "Win32_BaseBoard"
    $bios  = Get-WmiOrCim "Win32_BIOS"
    $boardMfr = if ($board) { $board.Manufacturer } else { "Unknown" }
    $boardProd = if ($board) { $board.Product } else { "Unknown" }
    $biosVer = if ($bios) { $bios.SMBIOSBIOSVersion } else { "Unknown" }
    $biosDate = if ($bios -and $bios.ReleaseDate) { try { $bios.ReleaseDate.ToString("yyyy-MM-dd") } catch { "" } } else { "" }
    Add-AuditResult "Hardware & BIOS" "Motherboard & BIOS" "$boardMfr $boardProd | BIOS: $biosVer $(if ($biosDate) {"($biosDate)"})" "INFO" "Latest stable BIOS RAM aur NVMe stability improve karta hai."

    $ramSticks = @(Get-WmiOrCim "Win32_PhysicalMemory")
    $ramShort = "Unknown RAM"
    if ($ramSticks.Count -gt 0) {
        $totalGB = [math]::Round((($ramSticks | Measure-Object -Property Capacity -Sum).Sum) / 1GB, 0)
        $speeds = @()
        foreach ($s in $ramSticks) {
            if ($s.ConfiguredClockSpeed -and $s.ConfiguredClockSpeed -gt 0) { $speeds += [int]$s.ConfiguredClockSpeed }
            elseif ($s.Speed -and $s.Speed -gt 0) { $speeds += [int]$s.Speed }
        }
        $uniqSpeed = ($speeds | Select-Object -Unique) -join "/"
        $minSpeed = if ($speeds.Count -gt 0) { ($speeds | Measure-Object -Minimum).Minimum } else { 0 }
        $isDDR5 = ($ramSticks[0].SMBIOSMemoryType -eq 34) -or ($minSpeed -ge 4800)
        $ramShort = "${totalGB}GB ($($ramSticks.Count)x @ ${uniqSpeed}MHz)"

        if ($ramSticks.Count -eq 1) { Add-AuditResult "Hardware & BIOS" "RAM Configuration" $ramShort "FAIL" "Single-channel RAM gaming FPS kam karta hai. Dual-channel use karein." }
        elseif ($isDDR5 -and $minSpeed -le 4800) { Add-AuditResult "Hardware & BIOS" "RAM Speed (XMP/EXPO)" $ramShort "WARN" "DDR5 base 4800 MHz par hai. BIOS mein XMP/EXPO check karein." }
        elseif ((-not $isDDR5) -and $minSpeed -le 2666 -and $minSpeed -gt 0) { Add-AuditResult "Hardware & BIOS" "RAM Speed (XMP/EXPO)" $ramShort "WARN" "DDR4 base speed par lag rahi hai. BIOS mein XMP check karein." }
        else { Add-AuditResult "Hardware & BIOS" "RAM Configuration" $ramShort "PASS" "Multi-channel & optimized RAM speed active hai." }
    }
    $UI["CardCpuRam"].Text = "$cpuShort`n$ramShort"

    $gpus = @(Get-WmiOrCim "Win32_VideoController" | Where-Object { $_.Name -notmatch "Microsoft Basic|Virtual|Parsec|Remote" })
    $gpuTile = "No Discrete GPU"
    foreach ($gpu in $gpus) {
        $vramText = ""
        $drvDate = if ($gpu.DriverDate) { try { $gpu.DriverDate.ToString("yyyy-MM-dd") } catch { "" } } else { "" }
        $daysOld = if ($gpu.DriverDate) { try { [math]::Round(((Get-Date) - $gpu.DriverDate).TotalDays) } catch { 0 } } else { 0 }
        try {
            $regAdapters = Get-ChildItem "HKLM:\SYSTEM\ControlSet001\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}" -ErrorAction SilentlyContinue | Where-Object { $_.PSChildName -match '^\d{4}$' }
            foreach ($ra in $regAdapters) {
                $props = Get-ItemProperty $ra.PSPath -ErrorAction SilentlyContinue
                if ($props.DriverDesc -eq $gpu.Name -and $props.'HardwareInformation.qwMemorySize') {
                    $raw = $props.'HardwareInformation.qwMemorySize'
                    if ($raw -is [byte[]] -and $raw.Length -ge 8) { $bytes = [BitConverter]::ToUInt64($raw, 0) }
                    elseif ($raw -is [byte[]] -and $raw.Length -ge 4) { $bytes = [BitConverter]::ToUInt32($raw, 0) }
                    else { $bytes = [uint64]$raw }
                    if ($bytes -gt 0) { $vramText = " | VRAM: $([math]::Round($bytes / 1GB, 0)) GB" }
                    break
                }
            }
        } catch {}
        $gpuTile = "$($gpu.Name)$vramText"
        $gSt = if ($daysOld -gt 180) { "WARN" } else { "PASS" }
        $gAdv = if ($daysOld -gt 180) { "GPU driver $daysOld din purana hai. Latest stable driver check karein." } else { "GPU driver up-to-date hai ($daysOld din purana)." }
        Add-AuditResult "Hardware & BIOS" "Graphics Card (GPU)" "$($gpu.Name)$vramText | Driver: $($gpu.DriverVersion) $(if ($drvDate) {"($drvDate)"})" $gSt $gAdv
    }

    if ($Script:OSInfo.Family -in @("Win10","Win11")) {
        try {
            $sb = Confirm-SecureBootUEFI -ErrorAction Stop
            if ($sb) { Add-AuditResult "Hardware & BIOS" "Secure Boot (UEFI)" "Enabled" "PASS" "Vanguard & modern anti-cheats ke liye ready." }
            else     { Add-AuditResult "Hardware & BIOS" "Secure Boot (UEFI)" "Disabled" "WARN" "Modern anti-cheats ke liye BIOS mein Secure Boot ON karein." }
        } catch {}
        try {
            $tpm = Get-Tpm -ErrorAction Stop
            if ($tpm.TpmPresent -and $tpm.TpmReady) { Add-AuditResult "Hardware & BIOS" "TPM 2.0" "Present & Ready" "PASS" "Windows 11 & anti-cheat ready." }
            else { Add-AuditResult "Hardware & BIOS" "TPM 2.0" "Not Ready" "WARN" "BIOS mein fTPM / PTT enable karein." }
        } catch {}
        try {
            $dg = Get-WmiOrCim "Win32_DeviceGuard" "root\Microsoft\Windows\DeviceGuard"
            $hvci = Get-RegValue "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity" "Enabled"
            $vbsSt = if ($dg -and $dg.VirtualizationBasedSecurityStatus -eq 2) { "Running" } else { "Off" }
            $hvciSt = if ($hvci -eq 1) { "ON" } else { "OFF" }
            Add-AuditResult "Windows Gaming" "VBS & Core Isolation (HVCI)" "VBS: $vbsSt | HVCI: $hvciSt" "INFO" "Riot Vanguard/Faceit kabhi-kabhi HVCI ON maangte hain; agar ON hai to ise anti-cheat safety ke liye ON rehne dein."
        } catch {}
    }

        Test-ScanStopped
    # [3/9] Deep Device Manager Driver Audit
    Set-ScanProgress 35 "[3/9] Deep Scanning Device Manager for Missing / Error Drivers..."
    $errCodeMap = @{
        1 = "Not configured properly"; 10 = "Device cannot start"; 18 = "Reinstall drivers";
        22 = "Device disabled"; 28 = "Drivers NOT installed (Missing!)"; 31 = "Cannot load driver"; 43 = "Device reported problems"
    }
    $badDevices = @(Get-WmiOrCim "Win32_PnPEntity" | Where-Object { $_.ConfigManagerErrorCode -ne 0 -and $null -ne $_.ConfigManagerErrorCode })
    if ($DummyMode -and $badDevices.Count -eq 0) {
        $badDevices = @(
            [PSCustomObject]@{
                Name = "PCI Simple Communications Controller (Simulated Missing Driver)"
                ConfigManagerErrorCode = 28
                PNPDeviceID = "PCI\VEN_8086&DEV_7A68&SUBSYS_88821043&REV_11\3&11583659&0&B0"
            }
        )
    }
    if ($badDevices.Count -eq 0) {
        Add-AuditResult "Drivers" "Device Manager Deep Scan" "0 Missing / Error Drivers" "PASS" "Sabhi hardware drivers healthy aur properly installed hain."
    } else {
        foreach ($dev in $badDevices) {
            $code = [int]$dev.ConfigManagerErrorCode
            $desc = if ($errCodeMap.ContainsKey($code)) { $errCodeMap[$code] } else { "Error Code $code" }
            $vInfo = Get-DriverVendorInfo -PnpId $dev.PNPDeviceID -DeviceName $dev.Name -BoardMfr $boardMfr
            $Script:ProblemDrivers.Add([PSCustomObject]@{
                Name = $dev.Name; ErrorCode = $code; ErrorText = $desc; PNPId = $dev.PNPDeviceID
                HardwareId = $vInfo.HardwareId; Vendor = $vInfo.Vendor; VendorUrl = $vInfo.VendorUrl; CatalogUrl = $vInfo.CatalogUrl
            })
            $sev = if ($code -eq 22) { "WARN" } else { "FAIL" }
            Add-AuditResult "Drivers" "Problem Device: $($dev.Name)" "Code $code ($desc) | HWID: $($vInfo.HardwareId)" $sev "Tab [3. Missing Drivers] se 1-Click WHQL Install ya Official Link use karein."
        }
    }

        Test-ScanStopped
    # [4/9] All 16 Gaming, Power & OS Tweaks Audit (Accurate Detection)
    Set-ScanProgress 48 "[4/9] Auditing Gaming, Power & Latency Tweaks ($($Script:OSInfo.Family))..."
    foreach ($tw in $Script:TweakCatalog) {
        if (-not (Test-OSCompatible $tw)) {
            Add-AuditResult "Tweaks" $tw.Name "Skipped (Not for $($Script:OSInfo.Family))" "INFO" "OS-Guard ne incompatible tweak safely skip kiya."
            continue
        }
        $isAct = Test-TweakActive $tw
        if ($isAct) {
            $detail = if ($tw.Id -eq "T01_UltimatePower") { "Active: $((Get-ActivePowerSchemeInfo).Name)" } else { "Optimal / Enabled" }
            Add-AuditResult "Tweaks" $tw.Name $detail "PASS" $tw.Desc
        } else {
            # Optional advanced tweaks show INFO instead of false alarm if user prefers default, core gaming ones show WARN
            $isOptional = ($tw.Id -in @("T12_NetThrottling","T13_MMCSSGames","T14_FastStartup","T15_Hibernation","T16_CrossDevice"))
            $st = if ($isOptional) { "INFO" } else { "WARN" }
            Add-AuditResult "Tweaks" $tw.Name "Default / Not Applied" $st "Tab [5. Gaming & OS Tweaks] se Y/N permission ke saath apply kar sakte hain."
        }
    }

        Test-ScanStopped
    # [5/9] Display Resolution & Refresh Rate
    Set-ScanProgress 58 "[5/9] Checking Monitor Resolution & Refresh Rate..."
    $dispTile = "Display N/A"
    foreach ($gpu in $gpus) {
        if ($gpu.CurrentHorizontalResolution -and $gpu.CurrentRefreshRate) {
            $curHz = [int]$gpu.CurrentRefreshRate
            $maxHz = if ($gpu.MaxRefreshRate) { [int]$gpu.MaxRefreshRate } else { $curHz }
            $res = "$($gpu.CurrentHorizontalResolution)x$($gpu.CurrentVerticalResolution)"
            $dispTile = "$res @ ${curHz}Hz"
            if ($curHz -lt $maxHz -and $maxHz -gt 60) {
                Add-AuditResult "Display" "Resolution & Refresh Rate" "$res @ ${curHz}Hz (Max: ${maxHz}Hz)" "FAIL" "Monitor full Hz par nahi chal raha! Display Settings mein ${maxHz}Hz set karein."
            } else {
                Add-AuditResult "Display" "Resolution & Refresh Rate" "$res @ ${curHz}Hz (Max: ${maxHz}Hz)" "PASS" "High refresh rate properly active hai."
            }
        }
    }
    $UI["CardGpuDisp"].Text = "$gpuTile`n$dispTile"

        Test-ScanStopped
    # [6/9] Storage SMART Health, Temps, Free Space & 7-Day Stability Logs
    Set-ScanProgress 70 "[6/9] Inspecting SSD/NVMe Health, Free Space & 7-Day Crash Logs..."
    $diskCount = 0
    if (Get-Command Get-PhysicalDisk -ErrorAction SilentlyContinue) {
        $disks = @(Get-PhysicalDisk)
        $diskCount = $disks.Count
        foreach ($d in $disks) {
            $extra = ""
            try {
                $rel = $d | Get-StorageReliabilityCounter -ErrorAction Stop
                if ($rel.Temperature) { $extra += " | Temp: $($rel.Temperature) C" }
                if ($null -ne $rel.Wear) { $extra += " | Wear: $($rel.Wear)%" }
                if ($rel.ReadErrorsUncorrected -gt 0 -or $rel.WriteErrorsUncorrected -gt 0) {
                    $extra += " | Errors(R/W): $($rel.ReadErrorsUncorrected)/$($rel.WriteErrorsUncorrected)"
                }
            } catch {}
            $sizeGB = [math]::Round($d.Size / 1GB, 0)
            $st = if ($d.HealthStatus -ne "Healthy") { "FAIL" } else { "PASS" }
            Add-AuditResult "Storage & Logs" "Disk: $($d.FriendlyName)" "${sizeGB}GB | $($d.HealthStatus)$extra" $st "Drive healthy hai ($($d.BusType) / $($d.MediaType))."
        }
    }

    $vols = @(Get-WmiOrCim "Win32_LogicalDisk" | Where-Object { $_.DriveType -eq 3 -and $_.Size -gt 0 })
    foreach ($v in $vols) {
        $usedPct = [math]::Round((($v.Size - $v.FreeSpace) / $v.Size) * 100, 1)
        $freeGB = [math]::Round($v.FreeSpace / 1GB, 1)
        $st = if ($usedPct -ge 90) { "FAIL" } elseif ($usedPct -ge 80) { "WARN" } else { "PASS" }
        Add-AuditResult "Storage & Logs" "Drive $($v.DeviceID) Free Space" "$freeGB GB Free ($usedPct% Used)" $st "SSD performance ke liye kam se kam 15-20% free rakhein."
    }

    $since = (Get-Date).AddDays(-7)
    $nvmeCount = 0; $wheaCount = 0; $gpuCrashCount = 0; $kp41Count = 0
    try { $nvmeCount = @(Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='stornvme'; Id=11,129; StartTime=$since} -ErrorAction Stop).Count } catch {}
    try { $wheaCount = @(Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Microsoft-Windows-WHEA-Logger'; StartTime=$since} -ErrorAction Stop).Count } catch {}
    try { $gpuCrashCount = @(Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Display','nvlddmkm','amdkmdag'; Level=2,3; StartTime=$since} -ErrorAction Stop).Count } catch {}
    try { $kp41Count = @(Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Microsoft-Windows-Kernel-Power'; Id=41; StartTime=$since} -ErrorAction Stop).Count } catch {}

    if ($nvmeCount -gt 0) { Add-AuditResult "Storage & Logs" "NVMe Errors (stornvme 11/129 - 7d)" "$nvmeCount errors" "FAIL" "NVMe controller reset/disconnect mila hai." }
    else { Add-AuditResult "Storage & Logs" "NVMe Errors (stornvme 11/129 - 7d)" "0 errors" "PASS" "NVMe 100% stable chal raha hai." }

    if ($gpuCrashCount -gt 0) { Add-AuditResult "Storage & Logs" "GPU Driver Crashes (7d)" "$gpuCrashCount events" "WARN" "GPU TDR crash/reset hua hai." }
    else { Add-AuditResult "Storage & Logs" "GPU Driver Crashes (7d)" "0 errors" "PASS" "GPU driver 100% stable hai." }

    if ($wheaCount -gt 0) { Add-AuditResult "Storage & Logs" "WHEA Hardware Errors (7d)" "$wheaCount errors" "FAIL" "CPU voltage/RAM XMP ya PCIe error (Event Viewer mein date check karein)." }
    else { Add-AuditResult "Storage & Logs" "WHEA Hardware Errors (7d)" "0 errors" "PASS" "Zero CPU/RAM/PCIe hardware errors." }

    if ($kp41Count -gt 0) { Add-AuditResult "Storage & Logs" "Unexpected Shutdowns (KP-41, 7d)" "$kp41Count events" "WARN" "Pichle 7 din mein hard reboot/power cut hua hai." }
    else { Add-AuditResult "Storage & Logs" "Unexpected Shutdowns (KP-41, 7d)" "0 events" "PASS" "Koi unexpected shutdown nahi hua." }

    $UI["CardStorage"].Text = "$diskCount Drive(s) Healthy`nWHEA: $wheaCount | NVMe: $nvmeCount | KP41: $kp41Count"

        Test-ScanStopped
    # [7/9] Network Adapter (Ethernet vs Wi-Fi + Link Speed) & Ping/Jitter
    Set-ScanProgress 80 "[7/9] Checking Ethernet/Wi-Fi Link Speed & Live Ping/Jitter..."
    if (Get-Command Get-NetAdapter -ErrorAction SilentlyContinue) {
        $adapters = @(Get-NetAdapter | Where-Object { $_.Status -eq 'Up' -and $_.HardwareInterface -eq $true })
        foreach ($ad in $adapters) {
            $isWifi = ($ad.PhysicalMediaType -match "802.11|Wireless") -or ($ad.Name -match "Wi-Fi|Wireless")
            if ($isWifi) {
                Add-AuditResult "Network" "Active Adapter ($($ad.Name))" "Wi-Fi | Link: $($ad.LinkSpeed)" "WARN" "Competitive FPS ke liye LAN/Ethernet cable use karna best hota hai."
            } elseif ($ad.LinkSpeed -match "100 Mbps|10 Mbps") {
                Add-AuditResult "Network" "Active Adapter ($($ad.Name))" "Ethernet | Link: $($ad.LinkSpeed)" "WARN" "Ethernet 100 Mbps par capped hai! Cat6 cable ya Gigabit router port check karein."
            } else {
                Add-AuditResult "Network" "Active Adapter ($($ad.Name))" "Ethernet | Link: $($ad.LinkSpeed)" "PASS" "Full Gigabit+ wired Ethernet active hai."
            }
        }
    }

    $netTile = "Offline / Blocked"
    $pings = @()
    for ($pi = 1; $pi -le 4; $pi++) {
        Test-ScanStopped
        $onePing = Test-Connection -ComputerName "1.1.1.1" -Count 1 -ErrorAction SilentlyContinue
        if ($onePing) { $pings += $onePing }
    }
    if ($pings.Count -gt 0) {
        $times = @()
        foreach ($p in $pings) {
            if ($null -ne $p.ResponseTime) { $times += [int]$p.ResponseTime }
            elseif ($null -ne $p.Latency) { $times += [int]$p.Latency }
        }
        if ($times.Count -gt 0) {
            $avg = [math]::Round(($times | Measure-Object -Average).Average, 1)
            $jit = ($times | Measure-Object -Maximum).Maximum - ($times | Measure-Object -Minimum).Minimum
            $loss = [math]::Round(((4 - $times.Count) / 4) * 100, 0)
            $netTile = "Ping: ${avg}ms | Jitter: ${jit}ms"
            $st = if ($loss -gt 0 -or $jit -gt 15) { "FAIL" } elseif ($avg -gt 45 -or $jit -gt 5) { "WARN" } else { "PASS" }
            Add-AuditResult "Network" "Ping & Jitter (1.1.1.1)" "Avg: ${avg}ms | Jitter: ${jit}ms | Loss: ${loss}%" $st "Zero packet loss aur low jitter gaming ke liye ideal hai."
        }
    } else {
        Add-AuditResult "Network" "Ping & Jitter (1.1.1.1)" "No Response" "WARN" "Internet ya firewall check karein."
    }
    $UI["CardNetDrv"].Text = "Missing Drivers: $($Script:ProblemDrivers.Count)`n$netTile"

        Test-ScanStopped
    # [8/9] Background Bloat, RAM Usage, Startup & Pending Reboot
    Set-ScanProgress 89 "[8/9] Auditing Background Processes, Idle RAM & Startup Apps..."
    $procs = @(Get-Process)
    $procCount = $procs.Count
    $osNow = Get-WmiOrCim "Win32_OperatingSystem"
    $usedRamGB = [math]::Round(($osNow.TotalVisibleMemorySize - $osNow.FreePhysicalMemory) / 1MB, 1)
    $totRamGB  = [math]::Round($osNow.TotalVisibleMemorySize / 1MB, 1)
    $ramPct    = if ($totRamGB -gt 0) { [math]::Round(($usedRamGB / $totRamGB) * 100, 1) } else { 0 }

    Add-AuditResult "Bloat & Startup" "Running Processes" "$procCount processes active" $(if ($procCount -gt 240) {"WARN"} else {"PASS"}) "Kam background processes se 1% low FPS smooth rehte hain."
    Add-AuditResult "Bloat & Startup" "Idle RAM Usage" "${usedRamGB} GB / ${totRamGB} GB (${ramPct}%)" $(if ($ramPct -gt 50) {"WARN"} else {"PASS"}) "Gaming se pehle heavy browsers/unused apps close rakhein."

    $top5List = $procs | Group-Object Name | ForEach-Object {
        [PSCustomObject]@{ Name = $_.Name; MB = [math]::Round((($_.Group | Measure-Object WorkingSet64 -Sum).Sum / 1MB), 0) }
    } | Sort-Object MB -Descending | Select-Object -First 5
    $top5 = ($top5List | ForEach-Object { "$($_.Name) ($($_.MB)MB)" }) -join ", "
    Add-AuditResult "Bloat & Startup" "Top 5 RAM Processes" $top5 "INFO" "Jo gaming ke waqt nahi chahiye unhe close kar sakte hain."

    $watchList = @("WidgetService","Widgets","OneDrive","Teams","ms-teams","CrossDeviceResume","PhoneExperienceHost","GameBar","ArmouryCrate","L-Connect","iCUE","Overwolf","WallpaperEngine","msedge")
    $runningBloat = @($procs.Name | Select-Object -Unique | Where-Object { $watchList -contains $_ })
    if ($runningBloat.Count -gt 0) {
        Add-AuditResult "Bloat & Startup" "Background/Overlay Apps" ($runningBloat -join ", ") "WARN" "Yeh background mein CPU cycles ya overlay overhead le sakte hain."
    } else {
        Add-AuditResult "Bloat & Startup" "Background/Overlay Apps" "Clean (None detected)" "PASS" "System kaafi clean aur debloated hai."
    }

    $startupItems = @()
    foreach ($rk in @("HKCU:\Software\Microsoft\Windows\CurrentVersion\Run","HKLM:\Software\Microsoft\Windows\CurrentVersion\Run")) {
        if (Test-Path $rk) {
            $p = Get-ItemProperty $rk
            $p.PSObject.Properties | Where-Object { $_.Name -notmatch "^PS" } | ForEach-Object { $startupItems += $_.Name }
        }
    }
    $startPreview = if ($startupItems.Count -gt 0) { ($startupItems | Select-Object -Unique) -join ", " } else { "None" }
    Add-AuditResult "Bloat & Startup" "Startup Apps ($($startupItems.Count))" $startPreview $(if ($startupItems.Count -gt 10) {"WARN"} else {"PASS"}) "Task Manager > Startup Apps mein non-essential apps disable rakhein."

    $pend = Test-Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired"
    Add-AuditResult "Bloat & Startup" "Windows Update Pending Reboot" $(if ($pend) {"Yes (Reboot Required)"} else {"No"}) $(if ($pend) {"WARN"} else {"PASS"}) "Pending reboot hone par PC restart kar lein."

        Test-ScanStopped
    # [9/9] Core Gaming Runtimes ONLY (Accurate Detection - Zero False WARN)
    Set-ScanProgress 96 "[9/9] Verifying Core Gaming Runtimes (Registry & DLL Exact Check)..."
    $installedNames = Get-InstalledSoftwareNames
    foreach ($sw in $Script:SoftwareCatalog) {
        if (-not (Test-OSCompatible $sw)) {
            Add-AuditResult "Core Runtimes" $sw.Name "Skipped (Not for $($Script:OSInfo.Family))" "INFO" "OS-Guard active."
            continue
        }
        if (Test-SoftwareInstalled $sw $installedNames) {
            Add-AuditResult "Core Runtimes" $sw.Name "Installed & Verified" "PASS" $sw.Desc
        } else {
            Add-AuditResult "Core Runtimes" $sw.Name "Not Installed" "WARN" "Tab [4. Core Gaming Runtimes] se 1-click install karein."
        }
    }

    # Finalize Score & Export HTML
    $totalScored = $Script:PassCount + $Script:WarnCount + $Script:FailCount
    $Script:AuditScore = if ($totalScored -gt 0) { [math]::Round((($Script:PassCount + ($Script:WarnCount * 0.5)) / $totalScored) * 100, 0) } else { 100 }
    $scoreHex = if ($Script:AuditScore -ge 85) { "#22C55E" } elseif ($Script:AuditScore -ge 65) { "#F59E0B" } else { "#EF4444" }

    $UI["TxtScore"].Text = "$($Script:AuditScore) / 100"
    $UI["TxtScore"].Foreground = New-Brush $scoreHex
    $UI["PbScore"].Value = $Script:AuditScore
    $UI["PbScore"].Foreground = New-Brush $scoreHex
    $UI["TxtMiniStats"].Text = "PASS: $($Script:PassCount) | WARN: $($Script:WarnCount) | FAIL: $($Script:FailCount)"

    Test-ScanStopped
    $rep = Export-HtmlAuditReport
    Set-ScanProgress 100 "Deep Scan Complete! Score: $($Script:AuditScore)/100 | HTML Report Saved."
    Write-AppLog "Full Audit Complete: Score $($Script:AuditScore)/100 | PASS: $($Script:PassCount) | WARN: $($Script:WarnCount) | FAIL: $($Script:FailCount)" "DONE"

    Render-AuditList $Script:CurrentFilter
    Render-AllDynamicViews
    } catch {
        if ($_.Exception.Message -eq "SCAN_CANCELLED") {
            Set-ScanProgress 0 "Scan Stopped by User - Click 'Start Scan' or 'Restart Scan' anytime."
            Write-AppLog "Deep Scan stopped by user." "WARN"
            if ($Script:AuditResults.Count -gt 0) { Render-AuditList $Script:CurrentFilter }
            else { Render-ManualScanWelcome }
        } else {
            Write-AppLog "Scan error: $($_.Exception.Message)" "ERROR"
        }
    } finally {
        $Script:IsScanning = $false
        $UI["BtnStartScan"].IsEnabled = $true
        $UI["BtnStopScan"].IsEnabled = $false
        if ($Script:RestartScanRequested) {
            $Script:RestartScanRequested = $false
            Invoke-DeepAnalysis
        }
    }
}

# ------------------------------------------------------------------------------
# UI RENDERING FUNCTIONS FOR ALL 7 TABS
# ------------------------------------------------------------------------------
function Update-VaultBadge {
    $tCnt = @($Script:State.Tweaks.Values | Where-Object { $_.Applied }).Count
    $aCnt = @($Script:State.Apps.Values | Where-Object { $_.InstalledByTool }).Count
    $UI["TxtVaultSummary"].Text = "$tCnt Tweaks | $aCnt Runtimes Tracked"
}

function Update-FilterStyles {
    param([string]$ActiveKey)
    $map = @{
        "ALL"      = $UI["FltAll"]
        "ISSUES"   = $UI["FltIssues"]
        "DRIVERS"  = $UI["FltDrivers"]
        "TWEAKS"   = $UI["FltTweaks"]
        "SOFTWARE" = $UI["FltSoftware"]
    }
    foreach ($k in $map.Keys) {
        $map[$k].Style = $Script:Window.FindResource($(if ($k -eq $ActiveKey) {"PrimaryBtn"} else {"SecondaryBtn"}))
    }
}

function Render-AuditList {
    param([string]$Filter = "ALL")
    $Script:CurrentFilter = $Filter
    Update-FilterStyles $Filter
    $panel = $UI["AuditListPanel"]
    $panel.Children.Clear()

    foreach ($r in $Script:AuditResults) {
        if ($Filter -eq "ISSUES"   -and $r.Status -notin @("FAIL","WARN")) { continue }
        if ($Filter -eq "DRIVERS"  -and $r.Category -ne "Drivers") { continue }
        if ($Filter -eq "TWEAKS"   -and $r.Category -notin @("Tweaks","Windows Gaming")) { continue }
        if ($Filter -eq "SOFTWARE" -and $r.Category -ne "Core Runtimes") { continue }

        $card = New-CardShell
        $grid = New-Object System.Windows.Controls.Grid
        $c1 = New-Object System.Windows.Controls.ColumnDefinition; $c1.Width = [System.Windows.GridLength]::Auto
        $c2 = New-Object System.Windows.Controls.ColumnDefinition; $c2.Width = New-Object System.Windows.GridLength(1, [System.Windows.GridUnitType]::Star)
        $grid.ColumnDefinitions.Add($c1); $grid.ColumnDefinitions.Add($c2)

        switch ($r.Status) {
            "PASS" { $pill = New-PillBadge "PASS" "#052E16" "#4ADE80" "#166534" }
            "WARN" { $pill = New-PillBadge "WARN" "#451A03" "#FBBF24" "#92400E" }
            "FAIL" { $pill = New-PillBadge "FAIL" "#450A0A" "#F87171" "#991B1B" }
            default { $pill = New-PillBadge "INFO" "#0C2D48" "#3FA0ED" "#1E40AF" }
        }
        [System.Windows.Controls.Grid]::SetColumn($pill, 0)

        $sp = New-Object System.Windows.Controls.StackPanel
        $hdr = New-Object System.Windows.Controls.TextBlock
        $hdr.Text = "[$($r.Category)]  $($r.Check)"
        $hdr.Foreground = New-Brush "#F8FAFC"; $hdr.FontWeight = [System.Windows.FontWeights]::SemiBold; $hdr.FontSize = 13

        $val = New-Object System.Windows.Controls.TextBlock
        $val.Text = $r.Value
        $val.Foreground = New-Brush "#3FA0ED"; $val.FontFamily = New-Object System.Windows.Media.FontFamily("Consolas"); $val.FontSize = 12; $val.Margin = New-Object System.Windows.Thickness(0,2,0,0)

        $adv = New-Object System.Windows.Controls.TextBlock
        $adv.Text = $r.Advice
        $adv.Foreground = New-Brush "#94A3B8"; $adv.FontSize = 11.5; $adv.TextWrapping = "Wrap"; $adv.Margin = New-Object System.Windows.Thickness(0,2,0,0)

        $sp.Children.Add($hdr) | Out-Null; $sp.Children.Add($val) | Out-Null; $sp.Children.Add($adv) | Out-Null
        [System.Windows.Controls.Grid]::SetColumn($sp, 1)
        $grid.Children.Add($pill) | Out-Null; $grid.Children.Add($sp) | Out-Null
        $card.Child = $grid
        $panel.Children.Add($card) | Out-Null
    }
}

function Render-StatusDashboard {
    $panel = $UI["StatusListPanel"]
    $panel.Children.Clear()
    $installedNames = Get-InstalledSoftwareNames

    $h1 = New-Object System.Windows.Controls.TextBlock
    $h1.Text = "GAMING & OS ENGINEERING TWEAKS ($($Script:OSInfo.Family))"; $h1.Foreground = New-Brush "#3FA0ED"; $h1.FontWeight = [System.Windows.FontWeights]::Bold; $h1.FontSize = 12; $h1.Margin = New-Object System.Windows.Thickness(0,0,0,8)
    $panel.Children.Add($h1) | Out-Null

    foreach ($tw in $Script:TweakCatalog) {
        $card = New-CardShell
        $dp = New-Object System.Windows.Controls.DockPanel
        if (-not (Test-OSCompatible $tw)) { $pill = New-PillBadge "OS-BLOCKED" "#1E293B" "#94A3B8" "#334155" }
        elseif ($Script:State.Tweaks.ContainsKey($tw.Id) -and $Script:State.Tweaks[$tw.Id].Applied) { $pill = New-PillBadge "APPLIED BY STUDIO (REVERSIBLE)" "#052E16" "#4ADE80" "#166534" }
        elseif (Test-TweakActive $tw) { $pill = New-PillBadge "ALREADY OPTIMAL" "#0C2D48" "#3FA0ED" "#1E40AF" }
        else { $pill = New-PillBadge "NOT APPLIED" "#451A03" "#FBBF24" "#92400E" }

        [System.Windows.Controls.DockPanel]::SetDock($pill, [System.Windows.Controls.Dock]::Right)
        $dp.Children.Add($pill) | Out-Null

        $tb = New-Object System.Windows.Controls.TextBlock
        $tb.Text = "$($tw.Name)  [$($tw.Category)]"; $tb.Foreground = New-Brush "#F8FAFC"; $tb.FontSize = 12.5; $tb.FontWeight = [System.Windows.FontWeights]::SemiBold; $tb.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        $dp.Children.Add($tb) | Out-Null
        $card.Child = $dp
        $panel.Children.Add($card) | Out-Null
    }

    $h2 = New-Object System.Windows.Controls.TextBlock
    $h2.Text = "CORE GAMING RUNTIMES (ZERO BLOAT)"; $h2.Foreground = New-Brush "#C084FC"; $h2.FontWeight = [System.Windows.FontWeights]::Bold; $h2.FontSize = 12; $h2.Margin = New-Object System.Windows.Thickness(0,14,0,8)
    $panel.Children.Add($h2) | Out-Null

    foreach ($sw in $Script:SoftwareCatalog) {
        $card = New-CardShell
        $dp = New-Object System.Windows.Controls.DockPanel
        if (-not (Test-OSCompatible $sw)) { $pill = New-PillBadge "OS-BLOCKED" "#1E293B" "#94A3B8" "#334155" }
        elseif ($Script:State.Apps.ContainsKey($sw.Id) -and $Script:State.Apps[$sw.Id].InstalledByTool) { $pill = New-PillBadge "INSTALLED BY STUDIO" "#052E16" "#4ADE80" "#166534" }
        elseif (Test-SoftwareInstalled $sw $installedNames) { $pill = New-PillBadge "INSTALLED & VERIFIED" "#0C2D48" "#3FA0ED" "#1E40AF" }
        else { $pill = New-PillBadge "NOT INSTALLED" "#451A03" "#FBBF24" "#92400E" }

        [System.Windows.Controls.DockPanel]::SetDock($pill, [System.Windows.Controls.Dock]::Right)
        $dp.Children.Add($pill) | Out-Null

        $tb = New-Object System.Windows.Controls.TextBlock
        $tb.Text = "$($sw.Name)  [$($sw.Category)]"; $tb.Foreground = New-Brush "#F8FAFC"; $tb.FontSize = 12.5; $tb.FontWeight = [System.Windows.FontWeights]::SemiBold; $tb.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        $dp.Children.Add($tb) | Out-Null
        $card.Child = $dp
        $panel.Children.Add($card) | Out-Null
    }
}

function Render-DriversView {
    $panel = $UI["DriverListPanel"]
    $panel.Children.Clear()

    if ($Script:ProblemDrivers.Count -eq 0) {
        $card = New-CardShell "#166534" "#052E16"
        $tb = New-Object System.Windows.Controls.TextBlock
        $tb.Text = "Device Manager Deep Scan Clean: 0 Missing ya Error Drivers detect hue hain! Optional signed drivers check karne ke liye upar '1-Click Official WHQL Driver Scan' button use karein."
        $tb.Foreground = New-Brush "#4ADE80"; $tb.FontSize = 13; $tb.TextWrapping = "Wrap"
        $card.Child = $tb
        $panel.Children.Add($card) | Out-Null
    } else {
        foreach ($d in $Script:ProblemDrivers) {
            $card = New-CardShell "#991B1B" "#16121A"
            $grid = New-Object System.Windows.Controls.Grid
            $c1 = New-Object System.Windows.Controls.ColumnDefinition; $c1.Width = New-Object System.Windows.GridLength(1, [System.Windows.GridUnitType]::Star)
            $c2 = New-Object System.Windows.Controls.ColumnDefinition; $c2.Width = [System.Windows.GridLength]::Auto
            $grid.ColumnDefinitions.Add($c1); $grid.ColumnDefinitions.Add($c2)

            $sp = New-Object System.Windows.Controls.StackPanel
            $t1 = New-Object System.Windows.Controls.TextBlock
            $t1.Text = "$($d.Name)  (Error Code $($d.ErrorCode): $($d.ErrorText))"; $t1.Foreground = New-Brush "#F87171"; $t1.FontWeight = [System.Windows.FontWeights]::Bold; $t1.FontSize = 13.5
            $t2 = New-Object System.Windows.Controls.TextBlock
            $t2.Text = "Hardware ID: $($d.HardwareId)  |  Detected Vendor: $($d.Vendor)"; $t2.Foreground = New-Brush "#CBD5E1"; $t2.FontFamily = New-Object System.Windows.Media.FontFamily("Consolas"); $t2.FontSize = 11.5; $t2.Margin = New-Object System.Windows.Thickness(0,4,0,0)
            $sp.Children.Add($t1) | Out-Null; $sp.Children.Add($t2) | Out-Null
            [System.Windows.Controls.Grid]::SetColumn($sp, 0)

            $btns = New-Object System.Windows.Controls.StackPanel; $btns.Orientation = "Horizontal"; $btns.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
            $btnCat = New-StyledButton "MS Catalog Link" "PrimaryBtn"
            $btnCat.Tag = $d
            $btnCat.Add_Click({
                param($s, $e)
                $drv = $s.Tag
                if (Show-PermissionDialog "Open Microsoft Driver Catalog" "Device: $($drv.Name)`nExact Hardware ID Link: $($drv.CatalogUrl)" "Read-only official website") {
                    Write-AppLog "Opening MS Catalog: $($drv.CatalogUrl)" "LINK"
                    if (-not $DummyMode) { try { Start-Process $drv.CatalogUrl } catch {} }
                }
            })

            $btnVen = New-StyledButton "$($d.Vendor) Portal" "PurpleBtn"
            $btnVen.Tag = $d
            $btnVen.Add_Click({
                param($s, $e)
                $drv = $s.Tag
                if (Show-PermissionDialog "Open Official Vendor Portal" "Vendor: $($drv.Vendor)`nURL: $($drv.VendorUrl)" "Read-only official website") {
                    Write-AppLog "Opening Vendor Portal: $($drv.VendorUrl)" "LINK"
                    if (-not $DummyMode) { try { Start-Process $drv.VendorUrl } catch {} }
                }
            })

            $btns.Children.Add($btnCat) | Out-Null; $btns.Children.Add($btnVen) | Out-Null
            [System.Windows.Controls.Grid]::SetColumn($btns, 1)
            $grid.Children.Add($sp) | Out-Null; $grid.Children.Add($btns) | Out-Null
            $card.Child = $grid
            $panel.Children.Add($card) | Out-Null
        }
    }

    $portalCard = New-CardShell "#1E293B" "#111827"
    $psp = New-Object System.Windows.Controls.StackPanel
    $pt = New-Object System.Windows.Controls.TextBlock
    $pt.Text = "OFFICIAL VERIFIED DRIVER PORTALS (ZERO 3RD-PARTY DRIVER BOOSTERS)"; $pt.Foreground = New-Brush "#94A3B8"; $pt.FontSize = 11; $pt.FontWeight = [System.Windows.FontWeights]::Bold; $pt.Margin = New-Object System.Windows.Thickness(0,0,0,8)
    $psp.Children.Add($pt) | Out-Null

    $row = New-Object System.Windows.Controls.WrapPanel
    foreach ($p in @(
        @{ Name="NVIDIA Drivers"; Url="https://www.nvidia.com/en-in/drivers/" },
        @{ Name="AMD Drivers"; Url="https://www.amd.com/en/support/download/drivers.html" },
        @{ Name="Intel Drivers"; Url="https://www.intel.com/content/www/us/en/download-center/home.html" },
        @{ Name="Realtek Audio/LAN"; Url="https://www.realtek.com/Download/Index?cate_id=193" },
        @{ Name="ASUS Support"; Url="https://www.asus.com/support/download-center/" },
        @{ Name="MSI Support"; Url="https://www.msi.com/support/download" },
        @{ Name="Gigabyte Support"; Url="https://www.gigabyte.com/Support" }
    )) {
        $b = New-StyledButton $p.Name "SecondaryBtn"
        $b.Margin = New-Object System.Windows.Thickness(0,0,8,6)
        $b.Tag = $p
        $b.Add_Click({
            param($s, $e)
            $info = $s.Tag
            if (Show-PermissionDialog "Open $($info.Name)" "URL: $($info.Url)" "Read-only official site") {
                Write-AppLog "Opening $($info.Url)" "LINK"
                if (-not $DummyMode) { try { Start-Process $info.Url } catch {} }
            }
        })
        $row.Children.Add($b) | Out-Null
    }
    $psp.Children.Add($row) | Out-Null
    $portalCard.Child = $psp
    $panel.Children.Add($portalCard) | Out-Null
}

function Render-SoftwareView {
    $panel = $UI["SoftwareListPanel"]
    $panel.Children.Clear()
    $installedNames = Get-InstalledSoftwareNames

    foreach ($sw in $Script:SoftwareCatalog) {
        $compat = Test-OSCompatible $sw
        $isInst = if ($compat) { Test-SoftwareInstalled $sw $installedNames } else { $false }
        $byTool = ($Script:State.Apps.ContainsKey($sw.Id) -and $Script:State.Apps[$sw.Id].InstalledByTool)

        $card = New-CardShell
        $grid = New-Object System.Windows.Controls.Grid
        $c1 = New-Object System.Windows.Controls.ColumnDefinition; $c1.Width = New-Object System.Windows.GridLength(1, [System.Windows.GridUnitType]::Star)
        $c2 = New-Object System.Windows.Controls.ColumnDefinition; $c2.Width = [System.Windows.GridLength]::Auto
        $grid.ColumnDefinitions.Add($c1); $grid.ColumnDefinitions.Add($c2)

        $sp = New-Object System.Windows.Controls.StackPanel
        $topRow = New-Object System.Windows.Controls.StackPanel; $topRow.Orientation = "Horizontal"
        if (-not $compat) { $pill = New-PillBadge "NOT FOR $($Script:OSInfo.Family)" "#1E293B" "#94A3B8" "#334155" }
        elseif ($byTool)  { $pill = New-PillBadge "INSTALLED BY STUDIO" "#052E16" "#4ADE80" "#166534" }
        elseif ($isInst)  { $pill = New-PillBadge "INSTALLED & VERIFIED" "#0C2D48" "#3FA0ED" "#1E40AF" }
        else              { $pill = New-PillBadge "NOT INSTALLED" "#451A03" "#FBBF24" "#92400E" }

        $title = New-Object System.Windows.Controls.TextBlock
        $title.Text = $sw.Name; $title.Foreground = New-Brush "#F8FAFC"; $title.FontWeight = [System.Windows.FontWeights]::SemiBold; $title.FontSize = 13; $title.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        $topRow.Children.Add($pill) | Out-Null; $topRow.Children.Add($title) | Out-Null

        $desc = New-Object System.Windows.Controls.TextBlock
        $desc.Text = "[$($sw.Category)] $($sw.Desc)"; $desc.Foreground = New-Brush "#94A3B8"; $desc.FontSize = 11.5; $desc.TextWrapping = "Wrap"; $desc.Margin = New-Object System.Windows.Thickness(0,4,0,0)
        $sp.Children.Add($topRow) | Out-Null; $sp.Children.Add($desc) | Out-Null
        [System.Windows.Controls.Grid]::SetColumn($sp, 0)

        $btns = New-Object System.Windows.Controls.StackPanel; $btns.Orientation = "Horizontal"; $btns.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        if ($compat) {
            if (-not $isInst) {
                $bInst = New-StyledButton "1-Click Install" "PrimaryBtn"
                $bInst.Tag = $sw
                $bInst.Add_Click({ param($s,$e) Invoke-InstallSoftware $s.Tag })
                $btns.Children.Add($bInst) | Out-Null
            } else {
                $bUn = New-StyledButton "Uninstall" "DangerBtn"
                $bUn.Tag = $sw
                $bUn.Add_Click({ param($s,$e) Invoke-UninstallSoftware $s.Tag })
                $btns.Children.Add($bUn) | Out-Null
            }
            $bLink = New-StyledButton "Direct Link" "SecondaryBtn"
            $bLink.Tag = $sw
            $bLink.Add_Click({
                param($s,$e)
                $item = $s.Tag
                $u = if ($Script:OSInfo.Family -in @("Win7","Win8","Win81")) { $item.UrlLegacy } else { $item.UrlWin1011 }
                if (Show-PermissionDialog "Open Official Download Link" "Runtime: $($item.Name)`nURL: $u" "Read-only official link") {
                    Write-AppLog "Opening official link: $u" "LINK"
                    if (-not $DummyMode) { try { Start-Process $u } catch {} }
                }
            })
            $btns.Children.Add($bLink) | Out-Null
        }
        [System.Windows.Controls.Grid]::SetColumn($btns, 1)
        $grid.Children.Add($sp) | Out-Null; $grid.Children.Add($btns) | Out-Null
        $card.Child = $grid
        $panel.Children.Add($card) | Out-Null
    }
}

function Render-TweaksView {
    $panel = $UI["TweaksListPanel"]
    $panel.Children.Clear()

    foreach ($tw in $Script:TweakCatalog) {
        $compat = Test-OSCompatible $tw
        $active = if ($compat) { Test-TweakActive $tw } else { $false }
        $byTool = ($Script:State.Tweaks.ContainsKey($tw.Id) -and $Script:State.Tweaks[$tw.Id].Applied)

        $card = New-CardShell
        $grid = New-Object System.Windows.Controls.Grid
        $c1 = New-Object System.Windows.Controls.ColumnDefinition; $c1.Width = New-Object System.Windows.GridLength(1, [System.Windows.GridUnitType]::Star)
        $c2 = New-Object System.Windows.Controls.ColumnDefinition; $c2.Width = [System.Windows.GridLength]::Auto
        $grid.ColumnDefinitions.Add($c1); $grid.ColumnDefinitions.Add($c2)

        $sp = New-Object System.Windows.Controls.StackPanel
        $topRow = New-Object System.Windows.Controls.StackPanel; $topRow.Orientation = "Horizontal"
        if (-not $compat) { $pill = New-PillBadge "BLOCKED ($($Script:OSInfo.Family))" "#1E293B" "#94A3B8" "#334155" }
        elseif ($byTool)  { $pill = New-PillBadge "APPLIED (BACKUP SAVED)" "#052E16" "#4ADE80" "#166534" }
        elseif ($active)  { $pill = New-PillBadge "ALREADY OPTIMAL" "#0C2D48" "#3FA0ED" "#1E40AF" }
        else              { $pill = New-PillBadge "NOT APPLIED" "#451A03" "#FBBF24" "#92400E" }

        $title = New-Object System.Windows.Controls.TextBlock
        $title.Text = $tw.Name; $title.Foreground = New-Brush "#F8FAFC"; $title.FontWeight = [System.Windows.FontWeights]::SemiBold; $title.FontSize = 13; $title.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        $topRow.Children.Add($pill) | Out-Null; $topRow.Children.Add($title) | Out-Null

        $desc = New-Object System.Windows.Controls.TextBlock
        $desc.Text = "[$($tw.Category)] $($tw.Desc)"; $desc.Foreground = New-Brush "#94A3B8"; $desc.FontSize = 11.5; $desc.TextWrapping = "Wrap"; $desc.Margin = New-Object System.Windows.Thickness(0,4,0,0)
        $sp.Children.Add($topRow) | Out-Null; $sp.Children.Add($desc) | Out-Null
        [System.Windows.Controls.Grid]::SetColumn($sp, 0)

        $btns = New-Object System.Windows.Controls.StackPanel; $btns.Orientation = "Horizontal"; $btns.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        if ($compat) {
            if (-not $active) {
                $bApp = New-StyledButton "Apply Tweak" "GreenBtn"
                $bApp.Tag = $tw
                $bApp.Add_Click({ param($s,$e) Invoke-ApplyTweak $s.Tag })
                $btns.Children.Add($bApp) | Out-Null
            }
            if ($byTool) {
                $bRev = New-StyledButton "Revert Default" "WarnBtn"
                $bRev.Tag = $tw
                $bRev.Add_Click({ param($s,$e) Invoke-RevertTweak $s.Tag })
                $btns.Children.Add($bRev) | Out-Null
            }
        }
        [System.Windows.Controls.Grid]::SetColumn($btns, 1)
        $grid.Children.Add($sp) | Out-Null; $grid.Children.Add($btns) | Out-Null
        $card.Child = $grid
        $panel.Children.Add($card) | Out-Null
    }
}

function Render-MaintView {
    $panel = $UI["MaintListPanel"]
    $panel.Children.Clear()

    $maintTools = @(
        @{ Id="M1"; BtnStyle="PrimaryBtn"; BtnTxt="Flush DNS"; Name="Flush DNS Resolver Cache (ipconfig /flushdns)"; Desc="Purana DNS cache clear karke fresh routing aur faster server lookup deta hai."; Action="FlushDns" },
        @{ Id="M2"; BtnStyle="WarnBtn";    BtnTxt="Full Net Reset"; Name="Full Network Stack Reset (Winsock + TCP/IP + DHCP Renew)"; Desc="High ping spikes, LAN glitches ya packet routing bugs fix karne ke liye ipconfig release/renew + netsh winsock & int ip reset chalata hai."; Action="NetReset" },
        @{ Id="M3"; BtnStyle="PurpleBtn";  BtnTxt="Reset Graphics"; Name="Live Graphics Driver Reset (Official Win + Ctrl + Shift + B)"; Desc="Screen flicker, black overlay ya GPU stuck clock fix karne ke liye 1-second safe Windows display driver restart trigger karta hai (beep + quick blink)."; Action="GpuReset" },
        @{ Id="M4"; BtnStyle="GreenBtn";   BtnTxt="Clean Caches"; Name="Clean Temp, DirectX & NVIDIA Shader Cache"; Desc="%TEMP%, Windows Temp, D3DSCache aur NVIDIA DXCache/GLCache safely clean karke game stutters & disk clutter kam karta hai."; Action="CleanTemp" },
        @{ Id="M5"; BtnStyle="SecondaryBtn"; BtnTxt="Restart Explorer"; Name="Restart Windows Explorer (Taskbar / UI Glitch Fix)"; Desc="Agar taskbar freeze ho ya icon glitch kare to bina PC reboot kiye explorer.exe cleanly restart karta hai."; Action="RestartExplorer" },
        @{ Id="M6"; BtnStyle="SecondaryBtn"; BtnTxt="Check Health"; Name="DISM System Image CheckHealth (100% Read-Only)"; Desc="Bina koi file badle Windows component store corruption check karta hai."; Action="DismCheck" },
        @{ Id="M7"; BtnStyle="SecondaryBtn"; BtnTxt="Run SFC Scan"; Name="System File Checker (sfc /scannow - Opens Elevated Window)"; Desc="Corrupted Windows system files ko official Microsoft cache se scan aur repair karta hai."; Action="SfcScan" },
        @{ Id="M8"; BtnStyle="SecondaryBtn"; BtnTxt="Inspect RAM"; Name="Show Top 10 RAM Consuming Processes in Live Log"; Desc="Currently sabse zyada RAM consume karne wale top 10 apps ko neeche Live Log mein print karta hai."; Action="TopRam" },
        @{ Id="M9"; BtnStyle="DangerBtn";    BtnTxt="Restart PC";  Name="Restart PC (Clean Reboot After Tweaks / Driver Install)"; Desc="HAGS, MPO, Network Reset ya Driver Install ke baad PC ko cleanly restart karne ke liye (5s countdown with Yes/No confirmation)."; Action="RestartPC" }
    )

    foreach ($m in $maintTools) {
        $card = New-CardShell
        $grid = New-Object System.Windows.Controls.Grid
        $c1 = New-Object System.Windows.Controls.ColumnDefinition; $c1.Width = New-Object System.Windows.GridLength(1, [System.Windows.GridUnitType]::Star)
        $c2 = New-Object System.Windows.Controls.ColumnDefinition; $c2.Width = [System.Windows.GridLength]::Auto
        $grid.ColumnDefinitions.Add($c1); $grid.ColumnDefinitions.Add($c2)

        $sp = New-Object System.Windows.Controls.StackPanel
        $t1 = New-Object System.Windows.Controls.TextBlock; $t1.Text = $m.Name; $t1.Foreground = New-Brush "#F8FAFC"; $t1.FontWeight = [System.Windows.FontWeights]::SemiBold; $t1.FontSize = 13
        $t2 = New-Object System.Windows.Controls.TextBlock; $t2.Text = $m.Desc; $t2.Foreground = New-Brush "#94A3B8"; $t2.FontSize = 11.5; $t2.TextWrapping = "Wrap"; $t2.Margin = New-Object System.Windows.Thickness(0,3,0,0)
        $sp.Children.Add($t1) | Out-Null; $sp.Children.Add($t2) | Out-Null
        [System.Windows.Controls.Grid]::SetColumn($sp, 0)

        $btn = New-StyledButton $m.BtnTxt $m.BtnStyle
        $btn.Tag = $m
        $btn.Add_Click({ param($s,$e) Invoke-MaintAction $s.Tag })
        [System.Windows.Controls.Grid]::SetColumn($btn, 1)

        $grid.Children.Add($sp) | Out-Null; $grid.Children.Add($btn) | Out-Null
        $card.Child = $grid
        $panel.Children.Add($card) | Out-Null
    }

    # Quick Built-in Windows Pro Shortcuts Card
    $qCard = New-CardShell "#1E293B" "#111827"
    $qsp = New-Object System.Windows.Controls.StackPanel
    $qt = New-Object System.Windows.Controls.TextBlock
    $qt.Text = "QUICK WINDOWS ENGINEER SHORTCUTS"; $qt.Foreground = New-Brush "#3FA0ED"; $qt.FontSize = 11; $qt.FontWeight = [System.Windows.FontWeights]::Bold; $qt.Margin = New-Object System.Windows.Thickness(0,0,0,8)
    $qsp.Children.Add($qt) | Out-Null

    $row = New-Object System.Windows.Controls.WrapPanel
    foreach ($sc in @(
        @{ Name="Event Viewer"; Cmd="eventvwr.msc" },
        @{ Name="Device Manager"; Cmd="devmgmt.msc" },
        @{ Name="Network Adapters"; Cmd="ncpa.cpl" },
        @{ Name="Power Options"; Cmd="powercfg.cpl" },
        @{ Name="DirectX Diag (dxdiag)"; Cmd="dxdiag.exe" },
        @{ Name="System Restore UI"; Cmd="rstrui.exe" }
    )) {
        $b = New-StyledButton $sc.Name "SecondaryBtn"
        $b.Margin = New-Object System.Windows.Thickness(0,0,8,6)
        $b.Tag = $sc
        $b.Add_Click({
            param($s,$e)
            $x = $s.Tag
            if (-not $DummyMode) { try { Start-Process $x.Cmd } catch {} }
            Write-AppLog "Launched Windows tool: $($x.Name) ($($x.Cmd))" "INFO"
        })
        $row.Children.Add($b) | Out-Null
    }
    $qsp.Children.Add($row) | Out-Null
    $qCard.Child = $qsp
    $panel.Children.Add($qCard) | Out-Null
}

function Render-RevertView {
    $panel = $UI["RevertListPanel"]
    $panel.Children.Clear()

    # Vault Location Info Banner
    $vInfo = New-CardShell "#1E40AF" "#0D172A"
    $vt = New-Object System.Windows.Controls.TextBlock
    $vt.Text = "Permanent Vault Files (Survives PC Shutdown & Months Later):`nPrimary : $($Script:StateFile)`nMirror  : $($Script:MirrorFile)`n.reg Backups: $($Script:RegBackupDir)"
    $vt.Foreground = New-Brush "#93C5FD"; $vt.FontFamily = New-Object System.Windows.Media.FontFamily("Consolas"); $vt.FontSize = 11; $vt.TextWrapping = "Wrap"
    $vInfo.Child = $vt
    $panel.Children.Add($vInfo) | Out-Null

    $foundAny = $false
    foreach ($tw in $Script:TweakCatalog) {
        if ($Script:State.Tweaks.ContainsKey($tw.Id) -and $Script:State.Tweaks[$tw.Id].Applied) {
            $foundAny = $true
            $rec = $Script:State.Tweaks[$tw.Id]
            $origSummary = if ($rec.ExistedOriginally) { "Original Pre-Tool Value: $($rec.OriginalValue)" } else { "Original State: Not Present (Will be cleanly removed on revert)" }

            $card = New-CardShell "#92400E" "#14141D"
            $grid = New-Object System.Windows.Controls.Grid
            $c1 = New-Object System.Windows.Controls.ColumnDefinition; $c1.Width = New-Object System.Windows.GridLength(1, [System.Windows.GridUnitType]::Star)
            $c2 = New-Object System.Windows.Controls.ColumnDefinition; $c2.Width = [System.Windows.GridLength]::Auto
            $grid.ColumnDefinitions.Add($c1); $grid.ColumnDefinitions.Add($c2)

            $sp = New-Object System.Windows.Controls.StackPanel
            $t1 = New-Object System.Windows.Controls.TextBlock; $t1.Text = "[TWEAK] $($tw.Name)"; $t1.Foreground = New-Brush "#FBBF24"; $t1.FontWeight = [System.Windows.FontWeights]::Bold; $t1.FontSize = 13
            $t2 = New-Object System.Windows.Controls.TextBlock; $t2.Text = "Applied: $($rec.AppliedAt)  |  $origSummary"; $t2.Foreground = New-Brush "#CBD5E1"; $t2.FontSize = 11.5; $t2.Margin = New-Object System.Windows.Thickness(0,3,0,0)
            $sp.Children.Add($t1) | Out-Null; $sp.Children.Add($t2) | Out-Null
            [System.Windows.Controls.Grid]::SetColumn($sp, 0)

            $btn = New-StyledButton "Revert to Default" "WarnBtn"
            $btn.Tag = $tw
            $btn.Add_Click({ param($s,$e) Invoke-RevertTweak $s.Tag })
            [System.Windows.Controls.Grid]::SetColumn($btn, 1)

            $grid.Children.Add($sp) | Out-Null; $grid.Children.Add($btn) | Out-Null
            $card.Child = $grid
            $panel.Children.Add($card) | Out-Null
        }
    }

    foreach ($sw in $Script:SoftwareCatalog) {
        if ($Script:State.Apps.ContainsKey($sw.Id) -and $Script:State.Apps[$sw.Id].InstalledByTool) {
            $foundAny = $true
            $rec = $Script:State.Apps[$sw.Id]
            $card = New-CardShell "#1E40AF" "#111827"
            $grid = New-Object System.Windows.Controls.Grid
            $c1 = New-Object System.Windows.Controls.ColumnDefinition; $c1.Width = New-Object System.Windows.GridLength(1, [System.Windows.GridUnitType]::Star)
            $c2 = New-Object System.Windows.Controls.ColumnDefinition; $c2.Width = [System.Windows.GridLength]::Auto
            $grid.ColumnDefinitions.Add($c1); $grid.ColumnDefinitions.Add($c2)

            $sp = New-Object System.Windows.Controls.StackPanel
            $t1 = New-Object System.Windows.Controls.TextBlock; $t1.Text = "[RUNTIME] $($sw.Name)"; $t1.Foreground = New-Brush "#3FA0ED"; $t1.FontWeight = [System.Windows.FontWeights]::Bold; $t1.FontSize = 13
            $t2 = New-Object System.Windows.Controls.TextBlock; $t2.Text = "Installed by Studio on $($rec.InstalledAt) via $($rec.Method)"; $t2.Foreground = New-Brush "#CBD5E1"; $t2.FontSize = 11.5; $t2.Margin = New-Object System.Windows.Thickness(0,3,0,0)
            $sp.Children.Add($t1) | Out-Null; $sp.Children.Add($t2) | Out-Null
            [System.Windows.Controls.Grid]::SetColumn($sp, 0)

            $btn = New-StyledButton "Uninstall Runtime" "DangerBtn"
            $btn.Tag = $sw
            $btn.Add_Click({ param($s,$e) Invoke-UninstallSoftware $s.Tag })
            [System.Windows.Controls.Grid]::SetColumn($btn, 1)

            $grid.Children.Add($sp) | Out-Null; $grid.Children.Add($btn) | Out-Null
            $card.Child = $grid
            $panel.Children.Add($card) | Out-Null
        }
    }

    if (-not $foundAny) {
        $empty = New-CardShell "#1F2937" "#111827"
        $tb = New-Object System.Windows.Controls.TextBlock
        $tb.Text = "Vault Clean: Abhi tak is Studio se koi bhi tweak apply ya runtime install nahi hua hai. Jaise hi aap koi change karenge, uska exact original pre-tool backup yahan permanently save hoga aur kabhi bhi 1-click mein reverse ho sakega."
        $tb.Foreground = New-Brush "#94A3B8"; $tb.FontSize = 12.5; $tb.TextWrapping = "Wrap"
        $empty.Child = $tb
        $panel.Children.Add($empty) | Out-Null
    }
}

function Render-AllDynamicViews {
    Update-VaultBadge
    Update-RestorePointBanner
    Render-StatusDashboard
    Render-DriversView
    Render-SoftwareView
    Render-TweaksView
    Render-MaintView
    Render-RevertView
}

# ------------------------------------------------------------------------------
# ACTION HANDLERS (ALL PROTECTED BY YES/NO MODAL + AUTO-RESTORE PROMPT)
# ------------------------------------------------------------------------------
function Invoke-ApplyTweak {
    param($Tweak)
    if (-not (Test-OSCompatible $Tweak)) {
        Write-AppLog "OS-Guard blocked $($Tweak.Name) on $($Script:OSInfo.Family)." "BLOCK"
        return
    }

    # Step 0 MANDATORY Gate: Pehle Restore Point YES hona zaroori hai, warna edit block!
    if (-not (Assert-RestorePointReady "Apply Tweak: $($Tweak.Name)")) { return }

    if (-not (Show-PermissionDialog "Apply Tweak: $($Tweak.Name)" "$($Tweak.Desc)`n`nOS Verified: $($Script:OSInfo.Family) ($($Script:OSInfo.Arch))")) { return }

    $alreadyBackedUp = $Script:State.Tweaks.ContainsKey($Tweak.Id)
    $origExisted = $false; $origVal = $null; $origType = ""; $extraBackup = @()

    if (-not $alreadyBackedUp) {
        switch ($Tweak.Type) {
            "UltimatePower" {
                $curPlan = Get-ActivePowerSchemeInfo
                $origExisted = $true; $origVal = $curPlan.Guid; $origType = "PowerPlanGuid"
                $extraBackup = $curPlan.Name
            }
            "RegSingle" {
                Export-RegKeySnapshot $Tweak.RegPath $Tweak.Id
                $origExisted = Test-RegValueExists $Tweak.RegPath $Tweak.RegName
                if ($origExisted) { $origVal = Get-RegValue $Tweak.RegPath $Tweak.RegName }
                $origType = $Tweak.RegType
            }
            "RegMulti" {
                Export-RegKeySnapshot $Tweak.RegPath $Tweak.Id
                foreach ($k in $Tweak.Keys) {
                    $ex = Test-RegValueExists $Tweak.RegPath $k.Name
                    $vl = if ($ex) { Get-RegValue $Tweak.RegPath $k.Name } else { $null }
                    $extraBackup += @{ Path = $Tweak.RegPath; Name = $k.Name; Existed = $ex; Value = $vl; RegType = $k.RegType }
                }
                if ($Tweak.ExtraReg) {
                    Export-RegKeySnapshot $Tweak.ExtraReg.Path ($Tweak.Id + "_Extra")
                    $ex2 = Test-RegValueExists $Tweak.ExtraReg.Path $Tweak.ExtraReg.Name
                    $vl2 = if ($ex2) { Get-RegValue $Tweak.ExtraReg.Path $Tweak.ExtraReg.Name } else { $null }
                    $extraBackup += @{ Path = $Tweak.ExtraReg.Path; Name = $Tweak.ExtraReg.Name; Existed = $ex2; Value = $vl2; RegType = $Tweak.ExtraReg.RegType }
                }
                $origExisted = $true; $origVal = "MultiKey ($($extraBackup.Count) keys)"; $origType = "RegMulti"
            }
            "WindowedOpt" {
                Export-RegKeySnapshot $Tweak.RegPath $Tweak.Id
                $origExisted = Test-RegValueExists $Tweak.RegPath $Tweak.RegName
                if ($origExisted) { $origVal = Get-RegValue $Tweak.RegPath $Tweak.RegName }
                $origType = "String"
            }
            "PowerCfg" {
                $origVal = Get-PowerCfgAcValue $Tweak.SubGroup $Tweak.Setting
                $origExisted = ($null -ne $origVal); $origType = "PowerCfg"
            }
            "BcdHpet" {
                $bcd = (bcdedit /enum "{current}") -join "`n"
                $origExisted = ($bcd -match "useplatformclock\s+Yes")
                $origVal = if ($origExisted) { "Yes" } else { "Default" }
                $origType = "BcdHpet"
            }
            "Hibernate" {
                $origVal = if (Test-Path "$env:SystemDrive\hiberfil.sys") { "ON" } else { "OFF" }
                $origExisted = $true; $origType = "Hibernate"
            }
        }
    }

    if (-not $DummyMode) {
        try {
            switch ($Tweak.Type) {
                "UltimatePower" {
                    $allPlans = (powercfg /list) -join "`n"
                    $ultGuid = ""
                    foreach ($ln in ($allPlans -split "`n")) {
                        if ($ln -match "Ultimate Performance" -and $ln -match "([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})") {
                            $ultGuid = $Matches[1]; break
                        }
                    }
                    if (-not $ultGuid) {
                        $dupOut = (powercfg -duplicatescheme e9a42b02-d5df-448d-aa00-03f14749eb61) -join " "
                        if ($dupOut -match "([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})") { $ultGuid = $Matches[1] }
                    }
                    if ($ultGuid) { powercfg /setactive $ultGuid | Out-Null }
                    else { powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c | Out-Null }
                }
                "RegSingle" {
                    if (-not (Test-Path $Tweak.RegPath)) { New-Item -Path $Tweak.RegPath -Force | Out-Null }
                    if ($Tweak.TargetHex) {
                        $cmdPath = $Tweak.RegPath.Replace("HKLM:\","HKLM\").Replace("HKCU:\","HKCU\")
                        reg add "$cmdPath" /v "$($Tweak.RegName)" /t REG_DWORD /d $($Tweak.TargetHex) /f | Out-Null
                    } else {
                        New-ItemProperty -Path $Tweak.RegPath -Name $Tweak.RegName -Value $Tweak.TargetValue -PropertyType $Tweak.RegType -Force | Out-Null
                    }
                }
                "RegMulti" {
                    if (-not (Test-Path $Tweak.RegPath)) { New-Item -Path $Tweak.RegPath -Force | Out-Null }
                    foreach ($k in $Tweak.Keys) {
                        New-ItemProperty -Path $Tweak.RegPath -Name $k.Name -Value $k.Value -PropertyType $k.RegType -Force | Out-Null
                    }
                    if ($Tweak.ExtraReg) {
                        if (-not (Test-Path $Tweak.ExtraReg.Path)) { New-Item -Path $Tweak.ExtraReg.Path -Force | Out-Null }
                        New-ItemProperty -Path $Tweak.ExtraReg.Path -Name $Tweak.ExtraReg.Name -Value $Tweak.ExtraReg.Value -PropertyType $Tweak.ExtraReg.RegType -Force | Out-Null
                    }
                }
                "WindowedOpt" {
                    if (-not (Test-Path $Tweak.RegPath)) { New-Item -Path $Tweak.RegPath -Force | Out-Null }
                    $curS = [string](Get-RegValue $Tweak.RegPath $Tweak.RegName)
                    $newS = if ($curS -match "SwapEffectUpgradeEnable=0") { $curS.Replace("SwapEffectUpgradeEnable=0","SwapEffectUpgradeEnable=1") } elseif ([string]::IsNullOrWhiteSpace($curS)) { "SwapEffectUpgradeEnable=1;" } else { $curS }
                    New-ItemProperty -Path $Tweak.RegPath -Name $Tweak.RegName -Value $newS -PropertyType String -Force | Out-Null
                }
                "PowerCfg" {
                    powercfg /setacvalueindex SCHEME_CURRENT $Tweak.SubGroup $Tweak.Setting $Tweak.TargetValue | Out-Null
                    powercfg /setactive SCHEME_CURRENT | Out-Null
                }
                "BcdHpet" {
                    bcdedit /deletevalue useplatformclock 2>&1 | Out-Null
                }
                "Hibernate" {
                    powercfg /h off | Out-Null
                }
            }
        } catch {
            Write-AppLog "Apply failed for $($Tweak.Name): $($_.Exception.Message)" "ERROR"
            return
        }
    }

    if (-not $alreadyBackedUp) {
        $Script:State.Tweaks[$Tweak.Id] = @{
            Applied = $true; AppliedAt = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
            ExistedOriginally = $origExisted; OriginalValue = $origVal; OriginalType = $origType; ExtraBackup = $extraBackup
        }
    } else {
        $Script:State.Tweaks[$Tweak.Id].Applied = $true
        $Script:State.Tweaks[$Tweak.Id].AppliedAt = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    }
    Save-SuiteState $Script:State
    Write-AppLog "Applied: $($Tweak.Name) | Permanent Backup saved to Dual-Vault." "SUCCESS"
    Render-AllDynamicViews
}

function Invoke-RevertTweak {
    param($Tweak, [switch]$SkipPrompt)
    if (-not $Script:State.Tweaks.ContainsKey($Tweak.Id)) { return }
    $rec = $Script:State.Tweaks[$Tweak.Id]
    if (-not $rec.Applied) { return }

    if (-not $SkipPrompt) {
        if (-not (Assert-RestorePointReady "Revert Tweak: $($Tweak.Name)")) { return }
        if (-not (Show-PermissionDialog "Revert Tweak: $($Tweak.Name)" "Aapki exact original pre-tool value restore ki jayegi (Saved on $($rec.AppliedAt))." "Reversible: Yes (Dobara apply kar sakte hain)")) { return }
    }

    if (-not $DummyMode) {
        try {
            switch ($Tweak.Type) {
                "UltimatePower" {
                    if ($rec.OriginalValue) { powercfg /setactive $rec.OriginalValue | Out-Null }
                }
                "RegSingle" {
                    if ($rec.ExistedOriginally) {
                        if (-not (Test-Path $Tweak.RegPath)) { New-Item -Path $Tweak.RegPath -Force | Out-Null }
                        New-ItemProperty -Path $Tweak.RegPath -Name $Tweak.RegName -Value $rec.OriginalValue -PropertyType $Tweak.RegType -Force | Out-Null
                    } else {
                        Remove-ItemProperty -Path $Tweak.RegPath -Name $Tweak.RegName -ErrorAction SilentlyContinue
                    }
                }
                "RegMulti" {
                    foreach ($bk in $rec.ExtraBackup) {
                        if ($bk.Existed) {
                            if (-not (Test-Path $bk.Path)) { New-Item -Path $bk.Path -Force | Out-Null }
                            New-ItemProperty -Path $bk.Path -Name $bk.Name -Value $bk.Value -PropertyType $bk.RegType -Force | Out-Null
                        } else {
                            Remove-ItemProperty -Path $bk.Path -Name $bk.Name -ErrorAction SilentlyContinue
                        }
                    }
                }
                "WindowedOpt" {
                    if ($rec.ExistedOriginally) {
                        New-ItemProperty -Path $Tweak.RegPath -Name $Tweak.RegName -Value $rec.OriginalValue -PropertyType String -Force | Out-Null
                    } else {
                        Remove-ItemProperty -Path $Tweak.RegPath -Name $Tweak.RegName -ErrorAction SilentlyContinue
                    }
                }
                "PowerCfg" {
                    if ($rec.ExistedOriginally -and $null -ne $rec.OriginalValue) {
                        powercfg /setacvalueindex SCHEME_CURRENT $Tweak.SubGroup $Tweak.Setting $rec.OriginalValue | Out-Null
                        powercfg /setactive SCHEME_CURRENT | Out-Null
                    }
                }
                "BcdHpet" {
                    if ($rec.OriginalValue -eq "Yes") { bcdedit /set useplatformclock true | Out-Null }
                }
                "Hibernate" {
                    if ($rec.OriginalValue -eq "ON") { powercfg /h on | Out-Null }
                }
            }
        } catch {
            Write-AppLog "Revert error ($($Tweak.Name)): $($_.Exception.Message)" "ERROR"
            return
        }
    }

    $Script:State.Tweaks[$Tweak.Id].Applied = $false
    Save-SuiteState $Script:State
    Write-AppLog "Reverted to exact original default: $($Tweak.Name)" "REVERT"
    Render-AllDynamicViews
}

function Invoke-InstallSoftware {
    param($Sw)
    if (-not (Test-OSCompatible $Sw)) {
        Write-AppLog "OS-Guard blocked $($Sw.Name) on $($Script:OSInfo.Family)." "BLOCK"
        return
    }
    if (-not (Assert-RestorePointReady "Install Runtime: $($Sw.Name)")) { return }
    $dlUrl = if ($Script:OSInfo.Family -in @("Win7","Win8","Win81")) { $Sw.UrlLegacy } else { $Sw.UrlWin1011 }
    if (-not (Show-PermissionDialog "Install Core Runtime: $($Sw.Name)" "$($Sw.Desc)`n`nMethod: $(if ($Script:OSInfo.HasWinget) {'Official Microsoft Winget (+ Direct Link Fallback)'} else {'Direct Official Download Link'})" "Reversible: Yes (Uninstall button available)")) { return }

    $ok = $false; $method = "DirectLink"
    if ($DummyMode) {
        Write-AppLog "[DUMMY] Installing $($Sw.WingetId)..." "DUMMY"
        $ok = $true; $method = "Winget-Sim"
    } elseif ($Script:OSInfo.HasWinget -and $Sw.WingetId) {
        Write-AppLog "Installing $($Sw.Name) via Microsoft Winget ($($Sw.WingetId))..." "INSTALL"
        $proc = Start-Process -FilePath "winget" -ArgumentList "install --id $($Sw.WingetId) -e --accept-source-agreements --accept-package-agreements" -Wait -PassThru
        # Winget exit code 0 = installed, -1978335189 = already installed & up-to-date
        if ($proc.ExitCode -eq 0 -or $proc.ExitCode -eq -1978335189) { $ok = $true; $method = "Winget" }
        else { Write-AppLog "Winget returned exit code $($proc.ExitCode). Offering official direct link..." "WARN" }
    } else {
        Write-AppLog "Winget unavailable on $($Script:OSInfo.Family). Providing official direct link..." "INFO"
    }

    if ($ok) {
        $Script:State.Apps[$Sw.Id] = @{ InstalledByTool = $true; InstalledAt = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss"); Method = $method; WingetId = $Sw.WingetId }
        Save-SuiteState $Script:State
        Write-AppLog "Installed & verified: $($Sw.Name)" "SUCCESS"
        Render-AllDynamicViews
    } else {
        if (Show-PermissionDialog "Auto-Install Unavailable - Open Official Link?" "Download Link for $($Sw.Name):`n$dlUrl" "Official Microsoft Download Page") {
            Write-AppLog "Opening official link: $dlUrl" "LINK"
            if (-not $DummyMode) { try { Start-Process $dlUrl } catch {} }
        }
    }
}

function Invoke-UninstallSoftware {
    param($Sw, [switch]$SkipPrompt)
    if (-not $SkipPrompt) {
        if (-not (Assert-RestorePointReady "Uninstall Runtime: $($Sw.Name)")) { return }
        if (-not (Show-PermissionDialog "Uninstall Runtime: $($Sw.Name)" "Package $($Sw.WingetId) remove kiya jayega." "Reversible: Yes (Dobara install kar sakte hain)")) { return }
    }
    if ($DummyMode) {
        if ($Script:State.Apps.ContainsKey($Sw.Id)) { $Script:State.Apps[$Sw.Id].InstalledByTool = $false }
        Save-SuiteState $Script:State
        Write-AppLog "[DUMMY] Uninstalled $($Sw.Name)." "DUMMY"
        Render-AllDynamicViews
        return
    }
    if ($Script:OSInfo.HasWinget -and $Sw.WingetId) {
        Write-AppLog "Uninstalling $($Sw.Name) via Winget..." "UNINSTALL"
        $proc = Start-Process -FilePath "winget" -ArgumentList "uninstall --id $($Sw.WingetId) -e" -Wait -PassThru
        if ($proc.ExitCode -eq 0) {
            if ($Script:State.Apps.ContainsKey($Sw.Id)) { $Script:State.Apps[$Sw.Id].InstalledByTool = $false }
            Save-SuiteState $Script:State
            Write-AppLog "Uninstalled: $($Sw.Name)" "SUCCESS"
            Render-AllDynamicViews
            return
        }
    }
    Write-AppLog "Auto-uninstall complete nahi hua - appwiz.cpl (Programs & Features) se remove kar sakte hain." "WARN"
}

function Invoke-WhqlDriverInstall {
    if (-not (Assert-RestorePointReady "1-Click WHQL Driver Install")) { return }
    if (-not (Show-PermissionDialog "1-Click Official WHQL Driver Scan & Install" "Microsoft Windows Update API se sirf OS-matched ($($Script:OSInfo.Family)) aur digitally signed hardware drivers search honge." "Reversible: Device Manager > Roll Back Driver")) { return }

    if ($DummyMode) {
        Write-AppLog "[DUMMY] Scanning Microsoft WHQL Catalog for $($Script:OSInfo.Family)..." "DUMMY"
        if (Show-PermissionDialog "Install 1 Official WHQL Driver?" "Driver: Intel Management Engine Interface (Microsoft Signed)" "Reversible: Yes") {
            $Script:ProblemDrivers.Clear()
            Write-AppLog "[DUMMY] Official driver installed! Missing drivers now 0." "SUCCESS"
            Render-DriversView
        }
        return
    }

    Write-AppLog "Querying Microsoft Windows Update WHQL Catalog (15-45 sec)..." "DRIVER"
    try {
        $session = New-Object -ComObject Microsoft.Update.Session
        $searcher = $session.CreateUpdateSearcher()
        $res = $searcher.Search("IsInstalled=0 and Type='Driver'")
        if ($res.Updates.Count -eq 0) {
            Write-AppLog "No pending WHQL drivers found on Windows Update. Use direct MS Catalog / Vendor buttons below." "INFO"
            return
        }
        $titles = @()
        for ($i = 0; $i -lt $res.Updates.Count; $i++) { $titles += " - " + $res.Updates.Item($i).Title }
        $listText = ($titles -join "`n")
        Write-AppLog "Found $($res.Updates.Count) WHQL driver(s)." "DRIVER"

        if (Show-PermissionDialog "Download & Install $($res.Updates.Count) Official WHQL Driver(s)?" $listText "Reversible: Device Manager Roll Back") {
            $coll = New-Object -ComObject Microsoft.Update.UpdateColl
            for ($i = 0; $i -lt $res.Updates.Count; $i++) { [void]$coll.Add($res.Updates.Item($i)) }
            $dl = $session.CreateUpdateDownloader(); $dl.Updates = $coll
            Write-AppLog "Downloading official WHQL drivers..." "DRIVER"
            $dl.Download() | Out-Null
            $inst = $session.CreateUpdateInstaller(); $inst.Updates = $coll
            Write-AppLog "Installing official WHQL drivers..." "DRIVER"
            $r = $inst.Install()
            Write-AppLog "Driver install complete | ResultCode: $($r.ResultCode) | RebootRequired: $($r.RebootRequired)" "SUCCESS"
        }
    } catch {
        Write-AppLog "Windows Update Driver API error: $($_.Exception.Message). Use direct MS Catalog / Vendor buttons!" "WARN"
    }
}

function Invoke-MaintAction {
    param($M)
    if ($M.Action -eq "RestartPC") { Invoke-RestartPC; return }
    if ($M.Action -in @("FlushDns","NetReset","CleanTemp","RestartExplorer","SfcScan")) {
        if (-not (Assert-RestorePointReady $M.Name)) { return }
    }
    if (-not (Show-PermissionDialog "Run Tool: $($M.Name)" $M.Desc "Safe Engineer Action")) { return }

    switch ($M.Action) {
        "FlushDns" {
            if ($DummyMode) { Write-AppLog "[DUMMY] DNS Resolver Cache flushed successfully." "SUCCESS"; return }
            ipconfig /flushdns | Out-Null
            Write-AppLog "Windows DNS Resolver Cache flushed successfully!" "SUCCESS"
        }
        "NetReset" {
            if ($DummyMode) { Write-AppLog "[DUMMY] Executed full Network Reset (Release/Renew/FlushDNS/Winsock/TCP-IP). Reboot recommended." "SUCCESS"; return }
            Write-AppLog "Resetting Network Stack (Winsock + TCP/IP + DNS + DHCP Renew)..." "NET"
            ipconfig /flushdns | Out-Null
            netsh winsock reset | Out-Null
            netsh int ip reset | Out-Null
            ipconfig /release | Out-Null
            ipconfig /renew | Out-Null
            Write-AppLog "Full Network Stack Reset complete! Best result ke liye PC ek baar restart karein." "SUCCESS"
        }
        "GpuReset" {
            if ($DummyMode) { Write-AppLog "[DUMMY] Triggered Live Graphics Driver Reset (Win+Ctrl+Shift+B)." "SUCCESS"; return }
            Write-AppLog "Triggering official Windows Graphics Driver Reset (Win+Ctrl+Shift+B)... Screen 1 sec blink karegi." "GPU"
            try {
                [WinGpuReset]::TriggerDriverRestart()
                Write-AppLog "Graphics Driver Reset triggered successfully!" "SUCCESS"
            } catch {
                Write-AppLog "Graphics Reset trigger error: $($_.Exception.Message)" "WARN"
            }
        }
        "CleanTemp" {
            if ($DummyMode) { Write-AppLog "[DUMMY] Cleared 538 MB from Temp, DirectX & NVIDIA Shader Caches." "SUCCESS"; return }
            $paths = @(
                $env:TEMP,
                "$env:SystemRoot\Temp",
                "$env:LOCALAPPDATA\D3DSCache",
                "$env:LOCALAPPDATA\NVIDIA\DXCache",
                "$env:LOCALAPPDATA\NVIDIA\GLCache"
            )
            $freed = 0
            foreach ($p in $paths) {
                if (Test-Path $p) {
                    Get-ChildItem -Path $p -Recurse -Force -ErrorAction SilentlyContinue | ForEach-Object {
                        if (-not $_.PSIsContainer) {
                            $sz = $_.Length
                            try { Remove-Item $_.FullName -Force -ErrorAction Stop; $freed += $sz } catch {}
                        }
                    }
                }
            }
            Write-AppLog "Cleaned $([math]::Round($freed / 1MB, 1)) MB from Temp, DirectX & NVIDIA Shader Caches." "SUCCESS"
        }
        "RestartExplorer" {
            if ($DummyMode) { Write-AppLog "[DUMMY] Restarted Windows Explorer (explorer.exe)." "SUCCESS"; return }
            Stop-Process -Name "explorer" -Force -ErrorAction SilentlyContinue
            Start-Sleep -Milliseconds 500
            if (-not (Get-Process -Name "explorer" -ErrorAction SilentlyContinue)) { Start-Process "explorer.exe" }
            Write-AppLog "Windows Explorer cleanly restarted!" "SUCCESS"
        }
        "DismCheck" {
            if ($DummyMode) { Write-AppLog "[DUMMY] DISM CheckHealth: No component store corruption detected." "SUCCESS"; return }
            Write-AppLog "Running DISM /Online /Cleanup-Image /CheckHealth..." "SCAN"
            $out = (dism /Online /Cleanup-Image /CheckHealth) -join " | "
            Write-AppLog "DISM Result: $out" "INFO"
        }
        "SfcScan" {
            if ($DummyMode) { Write-AppLog "[DUMMY] Launched sfc /scannow in elevated console." "SUCCESS"; return }
            Start-Process "cmd.exe" -ArgumentList "/k sfc /scannow"
            Write-AppLog "Launched 'sfc /scannow' in separate console window." "INFO"
        }
        "TopRam" {
            $top = Get-Process | Group-Object Name | ForEach-Object {
                [PSCustomObject]@{ Name = $_.Name; MB = [math]::Round((($_.Group | Measure-Object WorkingSet64 -Sum).Sum / 1MB), 0) }
            } | Sort-Object MB -Descending | Select-Object -First 10
            $summary = ($top | ForEach-Object { "$($_.Name)($($_.MB)MB)" }) -join ", "
            Write-AppLog "Top 10 RAM Processes: $summary" "INFO"
        }
    }
}

function Invoke-ResetAllToDefault {
    if (-not (Assert-RestorePointReady "Reset All Settings to Default")) { return }
    $appliedTweaks = @($Script:TweakCatalog | Where-Object { $Script:State.Tweaks.ContainsKey($_.Id) -and $Script:State.Tweaks[$_.Id].Applied })
    $toolApps = @($Script:SoftwareCatalog | Where-Object { $Script:State.Apps.ContainsKey($_.Id) -and $Script:State.Apps[$_.Id].InstalledByTool })

    $msg = "Vault-tracked Tweaks to Restore: $($appliedTweaks.Count)`nStudio-installed Runtimes found: $($toolApps.Count)`n`nSabhi registry, power scheme GUID, BCD timer aur hibernation tweaks apni exact original pre-tool values par wapas restore honge."
    if (-not (Show-PermissionDialog "RESET ALL TO DEFAULT VALUES" $msg "Full Permanent Vault Rollback")) { return }

    foreach ($tw in $appliedTweaks) { Invoke-RevertTweak $tw -SkipPrompt }

    if ($toolApps.Count -gt 0) {
        $appList = ($toolApps | ForEach-Object { $_.Name }) -join ", "
        if (Show-PermissionDialog "Uninstall Studio-Installed Runtimes Too?" "Kya aap in $($toolApps.Count) runtimes ko bhi uninstall karna chahte hain?`n$appList" "Optional: NO select karne par runtimes installed rahenge") {
            foreach ($sw in $toolApps) { Invoke-UninstallSoftware $sw -SkipPrompt }
        }
    }

    if (Show-PermissionDialog "Restore Windows Factory Power Schemes?" "Optional: 'powercfg -restoredefaultschemes' chala kar saare Windows Power Plans factory default karein?" "Optional step") {
        if (-not $DummyMode) { powercfg -restoredefaultschemes | Out-Null }
        Write-AppLog "Windows Power Schemes restored to factory default." "REVERT"
    }

    Write-AppLog "RESET ALL TO DEFAULT COMPLETE! Reboot recommended for kernel/MPO/HAGS settings." "SUCCESS"
    Render-AllDynamicViews
}

# ------------------------------------------------------------------------------
# NAVIGATION & EVENT WIRING (FULL ACTIVE + HOVER VISUAL FEEDBACK)
# ------------------------------------------------------------------------------
$NavMap = @(
    @{ Btn=$UI["NavAudit"];    View=$UI["ViewAudit"] },
    @{ Btn=$UI["NavStatus"];   View=$UI["ViewStatus"] },
    @{ Btn=$UI["NavDrivers"];  View=$UI["ViewDrivers"] },
    @{ Btn=$UI["NavSoftware"]; View=$UI["ViewSoftware"] },
    @{ Btn=$UI["NavTweaks"];   View=$UI["ViewTweaks"] },
    @{ Btn=$UI["NavMaint"];    View=$UI["ViewMaint"] },
    @{ Btn=$UI["NavReset"];    View=$UI["ViewReset"] }
)

function Switch-Tab {
    param([string]$ViewName)
    foreach ($item in $NavMap) {
        if ($item.View.Name -eq $ViewName) {
            $item.View.Visibility = [System.Windows.Visibility]::Visible
            $item.Btn.Background = New-Brush "#17253D"
            $item.Btn.BorderBrush = New-Brush "#3FA0ED"
            $item.Btn.Foreground = New-Brush "#FFFFFF"
        } else {
            $item.View.Visibility = [System.Windows.Visibility]::Collapsed
            $item.Btn.Background = New-Brush "Transparent"
            $item.Btn.BorderBrush = New-Brush "Transparent"
            $item.Btn.Foreground = New-Brush "#CBD5E1"
        }
    }
    if ($ViewName -eq "ViewStatus") { Render-StatusDashboard }
    if ($ViewName -eq "ViewReset")  { Render-RevertView }
}

foreach ($item in $NavMap) {
    $item.Btn.Tag = $item.View.Name
    $item.Btn.Add_Click({ param($s,$e) Switch-Tab $s.Tag })
}

$UI["TitleBar"].Add_MouseLeftButtonDown({ try { $Script:Window.DragMove() } catch {} })
$UI["BtnMin"].Add_Click({ $Script:Window.WindowState = [System.Windows.WindowState]::Minimized })
$UI["BtnMax"].Add_Click({
    if ($Script:Window.WindowState -eq [System.Windows.WindowState]::Maximized) { $Script:Window.WindowState = [System.Windows.WindowState]::Normal }
    else { $Script:Window.WindowState = [System.Windows.WindowState]::Maximized }
})
$UI["BtnClose"].Add_Click({ $Script:Window.Close() })

$UI["BtnStartScan"].Add_Click({ Invoke-DeepAnalysis })
$UI["BtnStopScan"].Add_Click({
    if ($Script:IsScanning) {
        $Script:CancelScan = $true
        $Script:RestartScanRequested = $false
        $UI["TxtScanStep"].Text = "Stopping scan cleanly..."
        Write-AppLog "Stop Scan requested by user..." "WARN"
    }
})
$UI["BtnRestartScan"].Add_Click({
    if ($Script:IsScanning) {
        $Script:CancelScan = $true
        $Script:RestartScanRequested = $true
        $UI["TxtScanStep"].Text = "Restarting scan from 0%..."
        Write-AppLog "Restart Scan requested by user..." "SCAN"
    } else {
        Invoke-DeepAnalysis
    }
})
$UI["BtnExportHtml"].Add_Click({
    if ($Script:LastReportPath -and (Test-Path $Script:LastReportPath)) {
        try { Start-Process $Script:LastReportPath } catch {}
        Write-AppLog "Opened HTML Report: $($Script:LastReportPath)" "INFO"
    } else {
        Write-AppLog "Pehle 'Start Scan' chalayein, uske baad HTML Report open kar sakte hain." "WARN"
    }
})
$UI["BtnSidebarRestore"].Add_Click({ $null = Invoke-CreateSystemRestorePoint })
$UI["BtnSidebarRestartPC"].Add_Click({ Invoke-RestartPC })
$UI["BtnBannerRestore"].Add_Click({ $null = Invoke-CreateSystemRestorePoint })
$UI["BtnRestorePoint"].Add_Click({ $null = Invoke-CreateSystemRestorePoint })

$UI["BtnNextControl"].Add_Click({ Switch-Tab "ViewTweaks" })
$UI["BtnRefreshStatus"].Add_Click({ Render-StatusDashboard; Write-AppLog "Live status refreshed." "INFO" })
$UI["BtnWuDriverInstall"].Add_Click({ Invoke-WhqlDriverInstall })

$UI["BtnInstallAllRuntimes"].Add_Click({
    if (-not (Assert-RestorePointReady "Install All Missing Core Runtimes")) { return }
    $instNames = Get-InstalledSoftwareNames
    foreach ($sw in $Script:SoftwareCatalog) {
        if ((Test-OSCompatible $sw) -and (-not (Test-SoftwareInstalled $sw $instNames))) {
            Invoke-InstallSoftware $sw
        }
    }
})

$UI["BtnApplyAllSafeTweaks"].Add_Click({
    if (-not (Assert-RestorePointReady "Apply All Missing Gaming Tweaks")) { return }
    foreach ($tw in $Script:TweakCatalog) {
        if ((Test-OSCompatible $tw) -and (-not (Test-TweakActive $tw))) {
            Invoke-ApplyTweak $tw
        }
    }
})

$UI["BtnResetAll"].Add_Click({ Invoke-ResetAllToDefault })
$UI["BtnClearLog"].Add_Click({ $UI["TxtLog"].Clear() })

$UI["FltAll"].Add_Click({ Render-AuditList "ALL" })
$UI["FltIssues"].Add_Click({ Render-AuditList "ISSUES" })
$UI["FltDrivers"].Add_Click({ Render-AuditList "DRIVERS" })
$UI["FltTweaks"].Add_Click({ Render-AuditList "TWEAKS" })
$UI["FltSoftware"].Add_Click({ Render-AuditList "SOFTWARE" })

$UI["TxtBadgeOS"].Text = "$($Script:OSInfo.Family.ToUpper()) $($Script:OSInfo.Arch.ToUpper()) | BUILD $($Script:OSInfo.Build)"
if ($DummyMode) { $UI["BadgeDummy"].Visibility = [System.Windows.Visibility]::Visible }
Update-RestorePointBanner
Switch-Tab "ViewAudit"

$Script:Window.Add_ContentRendered({
    Write-AppLog "$($Script:AppBrand) v$($Script:AppVersion) PRO Ready | OS: $($Script:OSInfo.Caption) ($($Script:OSInfo.Family)) | Admin: $($Script:OSInfo.IsAdmin)" "INIT"
    if ($DummyMode) { Write-AppLog "DUMMY SIMULATION MODE ACTIVE: Koi real change nahi hoga." "DUMMY" }
    elseif (-not $Script:OSInfo.IsAdmin) { Write-AppLog "WARNING: Admin rights nahi mile! Full features ke liye Admin se run karein." "WARN" }
    Write-AppLog "Manual Scan Mode Active: Click 'Start Scan' whenever you want to run the Deep Audit." "INFO"
    Render-ManualScanWelcome
    Render-AllDynamicViews
})

$null = $Script:Window.ShowDialog()

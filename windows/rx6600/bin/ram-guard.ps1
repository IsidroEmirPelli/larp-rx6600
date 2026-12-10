function Wait-LarpWithRamGuard {
    param(
        [Parameter(Mandatory)][System.Diagnostics.Process]$Game,
        [Parameter(Mandatory)][string]$GuardLog,
        [ref]$LastAvailable
    )
    if (-not ('LarpRamGuard' -as [type])) {
        Add-Type @'
using System;
using System.Runtime.InteropServices;
public static class LarpRamGuard {
    [StructLayout(LayoutKind.Sequential)]
    struct Status {
        public uint Length, Load;
        public ulong TotalPhysical, AvailablePhysical, TotalPageFile, AvailablePageFile,
                     TotalVirtual, AvailableVirtual, AvailableExtendedVirtual;
    }
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool GlobalMemoryStatusEx(ref Status status);
    public static ulong Available() {
        var status = new Status { Length = (uint)Marshal.SizeOf(typeof(Status)) };
        if (!GlobalMemoryStatusEx(ref status)) throw new System.ComponentModel.Win32Exception();
        return status.AvailablePhysical;
    }
}
'@
    }
    $sampleAt = [datetime]::MinValue
    $sampleFile = Join-Path (Split-Path -Parent $GuardLog) ("ram-{0}-{1}.csv" -f $Game.Id, $Game.StartTime.ToUniversalTime().ToString('yyyyMMdd-HHmmss'))
    while (-not $Game.WaitForExit(1000)) {
        $available = [LarpRamGuard]::Available()
        if ($null -ne $LastAvailable) { $LastAvailable.Value = [long]$available }
        if ($available -le 500MB) {
            $message = "$(Get-Date -Format o) RAM disponible: $available bytes (umbral 500 MiB). Cerrando LARP PID $($Game.Id)."
            if (-not $Game.HasExited) { $Game.Kill() }
            $Game.WaitForExit()
            try { Add-Content -LiteralPath $GuardLog -Value $message -ErrorAction Stop } catch { Write-Warning $_ }
            return $message
        }
        $now = [DateTime]::UtcNow
        if ($now -ge $sampleAt) {
            $sampleAt = $now.AddSeconds(5)
            try {
                $Game.Refresh()
                if (-not [IO.File]::Exists($sampleFile)) {
                    [IO.File]::WriteAllText($sampleFile, "utc,ram_disponible_bytes,residente_larp_bytes`r`n")
                }
                [IO.File]::AppendAllText($sampleFile, ('{0:o},{1},{2}' -f $now,$available,$Game.WorkingSet64) + [Environment]::NewLine)
            } catch { Write-Verbose "Muestra de RAM omitida: $_" }
        }
    }
}

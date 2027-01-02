param(
    [Parameter(Mandatory)][ValidateSet("build", "test")][string]$Command,
    [Parameter(Mandatory)][string]$Checkout,
    [Parameter(Mandatory)][string]$Artifact
)
$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

& git -C $Checkout diff --quiet HEAD --
if ($LASTEXITCODE -ne 0) {
    throw "Cannot archive a dirty or unreadable checkout"
}
$destination = [IO.Path]::GetFullPath($Artifact)
$folder = [IO.Path]::GetDirectoryName($destination)
[void][IO.Directory]::CreateDirectory($folder)
$temp = [IO.Path]::Combine($folder, ".release." + [Guid]::NewGuid().ToString("N"))
$start = [Diagnostics.ProcessStartInfo]::new()
$start.FileName = "git"
$start.UseShellExecute = $false
$start.RedirectStandardOutput = $true
foreach ($argument in @("-C", $Checkout, "archive", "--format=tar", "--prefix=release/", "HEAD")) {
    $start.ArgumentList.Add($argument)
}
try {
    $sink = [IO.File]::Open($temp, [IO.FileMode]::CreateNew)
    try {
        $process = [Diagnostics.Process]::Start($start)
        try {
            $process.StandardOutput.BaseStream.CopyTo($sink)
            $process.WaitForExit()
            if ($process.ExitCode -ne 0) { throw "git archive failed with exit $($process.ExitCode)" }
        } finally { $process.Dispose() }
    } finally { $sink.Dispose() }
    if ($Command -eq "build") {
        [IO.File]::Move($temp, $destination, $true)
    } else {
        $expected = [IO.File]::ReadAllBytes($temp)
        $actual = [IO.File]::ReadAllBytes($destination)
        if ($expected.Length -ne $actual.Length) { throw "Archive length differs" }
        for ($i = 0; $i -lt $expected.Length; $i++) {
            if ($expected[$i] -ne $actual[$i]) { throw "Archive bytes differ at position $i" }
        }
    }
} finally {
    if ([IO.File]::Exists($temp)) { [IO.File]::Delete($temp) }
}

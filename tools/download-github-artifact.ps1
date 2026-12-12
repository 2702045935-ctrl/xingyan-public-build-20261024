param(
    [Parameter(Mandatory = $true)]
    [long]$ArtifactId,
    [Parameter(Mandatory = $true)]
    [long]$ExpectedSize,
    [Parameter(Mandatory = $true)]
    [string]$OutputPath,
    [string]$Repository = "2702045935-ctrl/xingyan-public-build-20261024",
    [int]$Parts = 16
)

$ErrorActionPreference = "Stop"
$output = [IO.Path]::GetFullPath($OutputPath)
$outputDirectory = Split-Path -Parent $output
$partsDirectory = Join-Path $outputDirectory ".artifact-parts-$ArtifactId"
New-Item -ItemType Directory -Force -Path $outputDirectory | Out-Null
New-Item -ItemType Directory -Force -Path $partsDirectory | Out-Null

$token = gh auth token
$api = "https://api.github.com/repos/$Repository/actions/artifacts/$ArtifactId/zip"
$downloadUrl = & curl.exe -sS -L --fail -r 0-0 `
    -H "Authorization: Bearer $token" `
    -H "Accept: application/vnd.github+json" `
    -o NUL -w "%{url_effective}" $api
if ($LASTEXITCODE -ne 0 -or -not $downloadUrl) {
    throw "Unable to resolve artifact download URL"
}

$partSize = [long][Math]::Ceiling($ExpectedSize / $Parts)
$downloads = @()
for ($index = 0; $index -lt $Parts; $index += 1) {
    $start = [long]($index * $partSize)
    $end = [long][Math]::Min(
        $ExpectedSize - 1,
        (($index + 1) * $partSize) - 1
    )
    if ($start -gt $end) { continue }
    $partPath = Join-Path $partsDirectory ("{0:D2}.part" -f $index)
    $arguments = @(
        "-sS",
        "-L",
        "--fail",
        "--retry", "3",
        "--range", "$start-$end",
        "-o", $partPath,
        $downloadUrl
    )
    $downloads += Start-Process -FilePath "curl.exe" `
        -ArgumentList $arguments `
        -WindowStyle Hidden `
        -PassThru
}

$downloads | Wait-Process -Timeout 600
$failed = $downloads | Where-Object {
    -not $_.HasExited -or $_.ExitCode -ne 0
}
if ($failed) {
    throw "Parallel artifact download failed"
}

$partFiles = Get-ChildItem $partsDirectory -Filter "*.part" |
    Sort-Object Name
$actualSize = ($partFiles | Measure-Object Length -Sum).Sum
if ($actualSize -ne $ExpectedSize) {
    throw "Artifact size mismatch: expected $ExpectedSize, received $actualSize"
}

$target = [IO.File]::Create($output)
try {
    foreach ($part in $partFiles) {
        $source = [IO.File]::OpenRead($part.FullName)
        try {
            $source.CopyTo($target)
        } finally {
            $source.Dispose()
        }
    }
} finally {
    $target.Dispose()
}

Get-Item $output

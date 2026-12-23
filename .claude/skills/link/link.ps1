param(
	[switch]$Reset,
	[string]$AddOns = "C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns"
)

$ErrorActionPreference = "Stop"

$worktrees = @(git worktree list --porcelain | Where-Object { $_ -like "worktree *" })
if ($LASTEXITCODE -ne 0 -or $worktrees.Count -eq 0) {
	throw "Run this inside the bobo-frames repo."
}

$source = if ($Reset) { $worktrees[0].Substring(9) } else { git rev-parse --show-toplevel }
$source = [IO.Path]::GetFullPath($source)
if (-not (Test-Path -LiteralPath (Join-Path $source "BoboFrames.toc"))) {
	throw "$source has no BoboFrames.toc, so it is not the addon."
}
if (-not (Test-Path -LiteralPath $AddOns -PathType Container)) {
	throw "The AddOns folder does not exist: $AddOns"
}

$link = Join-Path $AddOns "BoboFrames"
$existing = Get-ChildItem -LiteralPath $AddOns -Force | Where-Object { $_.Name -eq "BoboFrames" }
$previous = $null
if ($existing) {
	if (-not $existing.LinkType) {
		throw "$link is a real folder, not a link. Move it away first."
	}
	$previous = @($existing.Target)[0]
	[IO.Directory]::Delete($link)
}

try {
	New-Item -ItemType Junction -Path $link -Target $source | Out-Null
} catch {
	if ($previous) {
		New-Item -ItemType Junction -Path $link -Target $previous | Out-Null
	}
	throw
}

Write-Output "Linked $link -> $source"
if ($previous) {
	Write-Output "Before: $previous"
}

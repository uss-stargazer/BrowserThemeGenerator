<#
.SYNOPSIS
  Generates Firefox extension for (.xpi) from an image and color(s).

.DESCRIPTION
  Creates .xpi archive containing a manifest.json and an optional image. The
  manifest.json is compiled using the parameters provided. While the manifest
  has many color options, this script abstract by accepting three colors: a
  primary, a frame background, and a toolbar background.
#>

param (
  [Parameter(Mandatory=$true)]
  [string]$Name,
  [string]$Description,
  [string]$ImagePath,
  [Parameter(Mandatory=$true)]
  [ValidateCount(3, 3)]
  [byte[]]$PrimaryRgb,
  [ValidateCount(3, 3)]
  [byte[]]$FrameBackgroundRgb,
  [ValidateCount(3, 3)]
  [byte[]]$ToolbarBackgroundRgb,
  [string]$OutFile
)

$PSNativeCommandUseErrorActionPreference = $true
$ErrorActionPreference = 'Stop'

class RgbColor {
  [ValidateRange(0, 255)][byte]$R
  [ValidateRange(0, 255)][byte]$G
  [ValidateRange(0, 255)][byte]$B

  RgbColor([byte]$r, [byte]$g, [byte]$b) {
    $this.R = $r
    $this.G = $g
    $this.B = $b
  }

  RgbColor([byte[]]$components) {
    if ($components.Count -ne 3) {
      throw "Invalid RgbColor; expected exactly 3 components"
    }
    $this.R, $this.G, $this.B = $components
  }

  [string]ToString() {
    return "rgba({0:D}, {1:D}, {2:D}, 1)" -f $this.R, $this.G, $this.B
  }

  [RgbColor]Clone() {
      return $this.MemberwiseClone()
  }

  # From 0-255 sRGB channel to 0-1 linear RGB channel
  hidden static [decimal]LinearizeRgbChannel([byte]$channel) {
    $c = [decimal]$channel / 255.0
    if ($c -le 0.04045) {
      return $c / 12.92
    }
    return [Math]::Pow(($c + 0.055) / 1.055, 2.4)
  }

  # From 0-1 linear RGB channel to 0-255 sRGB channel
  hidden static [byte]DelinearizeRgbChannel([decimal]$c) {
    if ($c -le 0.0031308) {
      $c = $c * 12.92
    } else {
      $c = [Math]::Pow($c, 1.0 / 2.4) * 1.055 - 0.055
    }
    return $c * 255
  }

  # Computes WCAG relative luminance; returns decimal 0-1
  [decimal]GetLuminance() {
    return 0.2126 * [RgbColor]::LinearizeRgbChannel($this.R) +
      0.7152 * [RgbColor]::LinearizeRgbChannel($this.G) +
      0.0722 * [RgbColor]::LinearizeRgbChannel($this.B)
  }

 
  # Converts 0-1 WCAG relative luminance to 0-100 CIELAB L* coordinate
  static [decimal]LuminanceToLightness([decimal]$Y) {
    if ($Y -gt 0.008856) {
      $L = [Math]::Pow($Y, 1.0 / 3.0)
    } else {
      $L = 7.787037 * $Y + 0.137931
    }
    return 116.0 * $L - 16.0
  }

  # Converts 0-100 CIELAB L* coordinate to 0-1 WCAG relative luminance
  static [decimal]LightnessToLuminance([decimal]$L) {
    $L = ($L + 16.0) / 116.0
    if ($L -gt 0.206896) {
      return [Math]::Pow($L, 3.0)
    }
    return 0.128419 * ($L - 0.137931)
  }

  [void]ScaleLuminance([decimal]$scale) {
    function ScaleChannel($channel) {
      $l = [RgbColor]::LinearizeRgbChannel($channel)
      $l = [Math]::Min(1.0, [Math]::Max(0.0, $l * $scale))
      return [RgbColor]::DelinearizeRgbChannel($l)
    }
    $this.R = ScaleChannel($this.R)
    $this.G = ScaleChannel($this.G)
    $this.B = ScaleChannel($this.B)
  }
}

$script:PrimaryColor = [RgbColor]::new($PrimaryRgb)
$script:FrameBackgroundColor = $null
if ($script:FrameBackgroundRgb) {
  $script:FrameBackgroundColor = [RgbColor]::new($script:FrameBackgroundRgb)
}
$script:ToolbarBackgroundColor = $null
if ($script:ToolbarBackgroundRgb) {
  $script:ToolbarBackgroundColor = [RgbColor]::new($script:ToolbarBackgroundRgb)
}

if (-not $script:OutFile) {
  $script:OutFile = "$script:Name.xpi"
}
while (Test-Path $script:OutFile) {
  $script:OutFile = ($script:OutFile -replace '\.xpi$', '') + " (1).xpi"
}
if (-not $script:Description) {
  $script:Description = $script:Name
}
Write-Verbose "OutFile: $script:OutFile"
Write-Verbose "Description: $script:Description"

function Resolve-Colors {
  # NOTE: This can be modified to taste; it's the offset from pure black/white
  # to make the background colors
  $lightnessOffsetByColorVar = @{
    # L* values are out of 100
    "FrameBackgroundColor" = @{
      dark = 5;
      light = 1;
    };
    "ToolbarBackgroundColor" = @{
      dark = 15;
      light = 10;
    }
  }

  $primaryLum = $script:PrimaryColor.GetLuminance()
  $primaryL = [RgbColor]::LuminanceToLightness($primaryLum)
  $primaryIsLight = $primaryL -gt 50.0
  Write-Debug "primaryIsLight: $primaryIsLight"

  foreach ($varName in $lightnessOffsetByColorVar.Keys) {
    $varValue = Get-Variable $varName -ValueOnly -Scope Script
    if ($varValue) {
      continue
    }
    Write-Verbose "Resolving $varName"

    if ($primaryIsLight) {
      $targetLOffset = $lightnessOffsetByColorVar[$varName]["dark"]
      $targetL = 0.0 + $targetLOffset
    } else {
      $targetLOffset = $lightnessOffsetByColorVar[$varName]["light"]
      $targetL = 100.0 - $targetLOffset
    }
    $targetLum = [RgbColor]::LightnessToLuminance($targetL) 
    $scale = $targetLum / $primaryLum
    Write-Debug "  target lightness: $targetL"
    Write-Debug "  target luminance: $targetLum"
    Write-Debug "  target scale $scale on primaryLum=$primaryLum"
    $targetColor = $script:PrimaryColor.Clone()
    $targetColor.ScaleLuminance($scale)

    Set-Variable $varName -Value $targetColor -Scope Script
    Write-Host "Auto ${varName}: $targetColor"
  }
}

function New-Manifest {
  $manifest = [ordered]@{
    "manifest_version" = 2;
    "name" = $script:Name;
    "description" = $script:Description;
    "version" = "1.0";
    "theme" = [ordered]@{
      "colors" = [ordered]@{
        "frame" = "$script:FrameBackgroundColor";
        "tab_background_text" = "$script:PrimaryColor";
        "toolbar" = "$script:ToolbarBackgroundColor";
        "bookmark_text" = "$script:PrimaryColor";
        "toolbar_field" = "$script:FrameBackgroundColor";
        "toolbar_field_text" = "$script:PrimaryColor";
        "tab_line" = "$script:PrimaryColor";
      };
    };
  }

  if ($script:ImagePath) {
    $manifest["theme"]["images"] = [ordered]@{
      "theme_frame" = Split-Path -Leaf $script:ImagePath;
    };
  }

  return $manifest
}

function New-XpiArchive([string]$path, [string]$out) {
  $ogPref = $ProgressPreference
  $ProgressPreference = 'SilentlyContinue'
  try {
    Write-Verbose "Compressing archive '$out.zip'..."
    Compress-Archive "$path/*" -DestinationPath "$out.zip"
    Move-Item "$out.zip" $out
  } finally {
    $ProgressPreference = $ogPref
  }
}

try {
  Resolve-Colors

  $temporaryDirectory = New-Item "FirefoxTheme.tmp" -Type Directory
  Write-Verbose "Temp dir: $temporaryDirectory"
  try {
    $manifest = Join-Path $temporaryDirectory "manifest.json"
    New-Manifest |
      ConvertTo-Json -Depth 5 |
      Set-Content -Path $manifest -Encoding UTF8

    if ($script:ImagePath) {
      Copy-Item $script:ImagePath $temporaryDirectory
    }

    New-XpiArchive $temporaryDirectory $script:OutFile
    Write-Host "Theme written to '$script:OutFile'"
  } finally {
    Write-Verbose "Removing temp dir..."
    Remove-Item $temporaryDirectory -Force -Recurse
  }
} catch {
  Write-Debug "Error at line $($_.InvocationInfo.ScriptLineNumber)"
  throw $_
}

function New-FirefoxTheme {
  <#
  .SYNOPSIS
    Generates Firefox extension (.xpi package archive) from a color palette and
    an optional image.

  .DESCRIPTION
    Creates .xpi archive containing a manifest.json and an optional image. The
    manifest.json is compiled using the parameters provided. While the manifest
    has many color options, this script abstracts them by accepting a
    [BrowserThemeBulder.ColorPalette] object.

  .PARAMETER Name
    Name of the Firefox theme.
  
  .PARAMETER Description
    Optional description of theme. Defaults to $Name.
  
  .PARAMETER ImagePath
    Optional path to image to display in the top right. Note that image background
    colors are not considered when resolving colors.
  
  .PARAMETER Palette
    The theme color palette.

  .PARAMETER OutFile
    Optional path to write the theme package XPI to. Defaults to "./$NAME.xpi".
  
  .PARAMETER NoPreview
    Do not print theme preview and automatically continue.
  
  .OUTPUTS
    System.IO.FileInfo. Returns the generated XPI file object.

  .EXAMPLE
    PS C:\> New-FirefoxTheme -Name 'Pikachu' -ImagePath 'cutepika.png' -Palette (New-BrowserPalette -PrimaryRgb 231, 208, 74)
    Creates a Pikachu-style theme.
  #>
  [CmdletBinding(SupportsShouldProcess)]
  param (
    [Parameter(Mandatory)]
    [string]$Name,
    [string]$Description,
    [Parameter(Mandatory)]
    [BrowserThemeBuilder.ColorPalette]$Palette,
    [string]$ImagePath,
    [string]$OutFile,
    [switch]$NoPreview
  )

  if (-not $PSBoundParameters.ContainsKey('ErrorAction')) {
    $ErrorActionPreference = 'Stop'
    $PSNativeCommandUseErrorActionPreference = $true
  }

  if (-not $OutFile) {
    $OutFile = "$Name.xpi"
    while (Test-Path $OutFile) {
      $OutFile = ($OutFile -replace '\.xpi$', '') + " (1).xpi"
    }
  } elseif (Test-Path $OutFile) {
    throw "'$OutFile' already exists"
  }
  if (-not $Description) {
    $Description = $Name
  }
  Write-Verbose "OutFile: $OutFile"
  Write-Verbose "Description: $Description"

  if (-not $NoPreview -and -not (Test-BrowserPalette $Palette)) {
    throw "Aborted"
  }

  $tempName = [System.Guid]::NewGuid().ToString()
  $tempDir = [System.IO.Path]::Combine([System.IO.Path]::GetTempPath(), $tempName)
  if ($PSCmdlet.ShouldProcess($tempDir, 'Temp XPI archive dir')) {
    New-Item -ItemType Directory -Path $tempDir | Out-Null
  }
  Write-Verbose "Building xpi archive in temp $tempDir"

  try {
    $manifest = [ordered]@{
      "manifest_version" = 2;
      "name"             = $Name;
      "description"      = $Description;
      "version"          = "1.0";
      "theme"            = [ordered]@{
        "colors" = [ordered]@{
          "frame"               = "$($Palette.FrameBackground)";
          "tab_background_text" = "$($Palette.Primary)";
          "toolbar"             = "$($Palette.ToolbarBackground)";
          "bookmark_text"       = "$($Palette.Primary)";
          "toolbar_field"       = "$($Palette.FrameBackground)";
          "toolbar_field_text"  = "$($Palette.Primary)";
          "tab_line"            = "$($Palette.Primary)";
        };
      };
    }

    if ($ImagePath) {
      $imageName = Split-Path -Leaf $ImagePath;
      $imageDest = Join-Path $tempDir $imageName
      Copy-Item -Path $ImagePath -Destination $imageDest

      $manifest["theme"]["images"] = [ordered]@{
        "theme_frame" = $imageName;
      };
    }

    $manifestDest = Join-Path $tempDir "manifest.json"
    $manifest |
    ConvertTo-Json -Depth 5 |
    Set-Content -Path $manifestDest -Encoding UTF8

    # XPI is just a zip archive
    if ($PSCmdlet.ShouldProcess($OutFile, 'XPI archive compression')) {
      $ogPref = $ProgressPreference
      $ProgressPreference = 'SilentlyContinue'
      try {
        Write-Verbose "Compressing archive '$tempDir/out.zip'..."
        Compress-Archive "$tempDir/*" -DestinationPath "$tempDir/out.zip"
        Move-Item "$tempDir/out.zip" $OutFile
      } finally {
        $ProgressPreference = $ogPref
      }
    }
  } finally {
    Write-Verbose "Removing temp dir"
    Remove-Item $tempDir -Force -Recurse
  }

  $xpi = Get-Item -Path $OutFile -ErrorAction SilentlyContinue
  if (-not $xpi) {
    throw "New XPI successful but the file does not exist!"
  }
  return $xpi
}

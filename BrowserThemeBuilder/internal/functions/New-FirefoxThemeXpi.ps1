function New-FirefoxThemeXpi {
  [CmdletBinding(SupportsShouldProcess)]
  param (
    [string]$Name,
    [string]$Description,
    [BrowserThemeBuilder.ColorPalette]$Palette,
    [string]$ImagePath,
    [string]$OutFile
  )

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
}

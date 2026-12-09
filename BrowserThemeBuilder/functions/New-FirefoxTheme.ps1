function New-FirefoxTheme {
  <#
  .SYNOPSIS
    Generates Firefox extension for (.xpi) from color(s) and an optional image.

  .DESCRIPTION
    Creates .xpi archive containing a manifest.json and an optional image. The
    manifest.json is compiled using the parameters provided. While the manifest
    has many color options, this script abstract by accepting three colors: a
    primary, a frame background (optional), and a toolbar background (optional).
    If any optional color is not passed as a parameter, it is resolved to a
    default based on color lightness.

  .PARAMETER Name
    Name of the Firefox theme.
  
  .PARAMETER Description
    Optional description of theme. Defaults to $Name.
  
  .PARAMETER ImagePath
    Optional path to image to display in the top right. Note that image background
    colors are not considered when resolving colors.
  
  .PARAMETER PrimaryRgb
    The primary theme color, which is used for text, foreground elemnts, icons, etc.
    Color is supplied in array of three channels like: Red, Blue, Green.

  .PARAMETER FrameBackgroundRgb
    Optional frame background color, which is displayed behind the toolbar and, if
    provided, the image. Color is supplied in array of three channels like: Red, Blue,
    Green.

  .PARAMETER ToolbarBackgroundRgb
    Optional toolbar background color. Color is supplied in array of three channels like:
    Red, Blue, Green.

  .PARAMETER OutFile
    Path to write the theme package XPI to.
  
  .PARAMETER NoPreview
    Do not print theme preview and automatically continue.
  
  .OUTPUTS
    System.IO.FileInfo. Returns the generated XPI file object.

  .EXAMPLE
    PS C:\> New-FirefoxTheme -Name 'Pikachu' -ImagePath 'cutepika.png' -PrimaryRgb 231, 208, 74
    Creates a Pikachu-style theme.
  #>

  [CmdletBinding(SupportsShouldProcess)]
  param (
    [Parameter(Mandatory = $true)]
    [string]$Name,
    [string]$Description,
    [string]$ImagePath,
    [Parameter(Mandatory = $true)]
    [ValidateCount(3, 3)]
    [byte[]]$PrimaryRgb,
    [ValidateCount(3, 3)]
    [byte[]]$FrameBackgroundRgb,
    [ValidateCount(3, 3)]
    [byte[]]$ToolbarBackgroundRgb,
    [string]$OutFile,
    [switch]$NoPreview
  )

  $PSNativeCommandUseErrorActionPreference = $true
  $ErrorActionPreference = 'Stop'

  if (-not $OutFile) {
    $OutFile = "$Name.xpi"
  }
  while (Test-Path $OutFile) {
    $OutFile = ($OutFile -replace '\.xpi$', '') + " (1).xpi"
  }
  if (-not $Description) {
    $Description = $Name
  }
  Write-Verbose "OutFile: $OutFile"
  Write-Verbose "Description: $Description"

  $primaryColor = [BrowserThemeBuilder.RgbColor]::FromChannels($PrimaryRgb)
  if ($FrameBackgroundRgb) {
    $frameBackgroundColor = [BrowserThemeBuilder.RgbColor]::FromChannels($FrameBackgroundRgb)
  }
  if ($ToolbarBackgroundRgb) {
    $toolbarBackgroundColor = [BrowserThemeBuilder.RgbColor]::FromChannels($ToolbarBackgroundRgb)
  }
  $palette = [BrowserThemeBuilder.ColorPalette]::New(
    $primaryColor,
    $frameBackgroundColor,
    $toolbarBackgroundColor,
    { param($msg) Write-Debug $msg }
  )

  if (-not $NoPreview -and -not (Test-ColorPalette $palette)) {
    throw "Aborted"
  }

  if ($PSCmdlet.ShouldProcess($OutFile, 'Generate XPI package archive')) {
    $options = @{
      Name        = $Name;
      Description = $Description;
      Palette     = $palette;
      ImagePath   = $ImagePath;
      OutFile     = $OutFile;
    }
    New-FirefoxThemeXpi @options

    $xpi = Get-Item -Path $OutFile -ErrorAction SilentlyContinue
    if (-not $xpi) {
      throw "XPI successfully created but the file does not exist!"
    }
    return $xpi
  }
}

function New-BrowserPalette {
  <#
  .DESCRIPTION
    Create a browser theme color palette. If some of the colors aren't supplied they
    are resolved to defaults based on the first color in this list that is supplied:
    PrimaryRgb, FrameBackgroundRgb, ToolbarBackgroundRgb.

  .PARAMETER PrimaryRgb
    The primary theme color, which is used for text, foreground elemnts, icons, etc.
    Color is supplied in array of three channels like: @(Red, Blue, Green).

  .PARAMETER FrameBackgroundRgb
    The frame background color, which is displayed behind the toolbar and, if
    provided, the image. Color is supplied in array of three channels like: @(Red, Blue,
    Green).

  .PARAMETER ToolbarBackgroundRgb
    The toolbar background color. Color is supplied in array of three channels like:
    @(Red, Blue, Green).

  .EXAMPLE
    PS C:\> New-BrowserPalette -PrimaryRgb 231, 208, 74
    Creates a Pikachu-style theme palette based on text color.
  #>
  [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
    'PSUseShouldProcessForStateChangingFunctions', '',
    Justification = 'Creates a PS object and does not modify system state'
  )]
  [CmdletBinding()]
  [OutputType([BrowserThemeBuilder.ColorPalette])]
  param (
    [ValidateCount(3, 3)]
    [byte[]]$PrimaryRgb,
    [ValidateCount(3, 3)]
    [byte[]]$FrameBackgroundRgb,
    [ValidateCount(3, 3)]
    [byte[]]$ToolbarBackgroundRgb
  )

  if (-not $PSBoundParameters.ContainsKey('ErrorAction')) {
    $ErrorActionPreference = 'Stop'
    $PSNativeCommandUseErrorActionPreference = $true
  }

  if ($PrimaryRgb) {
    $primaryColor = [BrowserThemeBuilder.RgbColor]::FromChannels($PrimaryRgb)
  }
  if ($FrameBackgroundRgb) {
    $frameBackgroundColor = [BrowserThemeBuilder.RgbColor]::FromChannels($FrameBackgroundRgb)
  }
  if ($ToolbarBackgroundRgb) {
    $toolbarBackgroundColor = [BrowserThemeBuilder.RgbColor]::FromChannels($ToolbarBackgroundRgb)
  }
  return [BrowserThemeBuilder.ColorPalette]::New(
    $primaryColor,
    $frameBackgroundColor,
    $toolbarBackgroundColor,
    { param($msg) Write-Debug $msg }
  )
}

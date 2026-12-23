function New-BrowserPalette {
  <#
  .DESCRIPTION
    Create a browser theme color palette. If some of the colors aren't supplied they
    are resolved to defaults based on the first color in this list that is supplied:
    PrimaryRgb, FrameBackgroundRgb, ToolbarBackgroundRgb. If no colors are supplied,
    PrimaryRgb defaults to black (rgba(0, 0, 0, 1)).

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
    Creates a Pikachu-style theme palette based on text color. Demonstrates color inference.

    PS C:\> New-BrowserPalette -FrameBackgroundRgb 13, 11, 1
    Creates the same Pikachu theme palette, but given the frame background color. Demonstrates color inference.

    PS C:\> New-BrowserPalette -FrameBackgroundRgb 43, 37, 6
    Creates the same Pikachu theme palette, but given the toolbar color. Demonstrates color inference.

    PS C:\> New-BrowserPalette -PrimaryRgb 231, 208, 74 -FrameBackgroundRgb 13, 11, 1 -ToolbarBackgroundRgb 43, 37, 6
    Creates a Pikachu-style theme palette without any color inference.
  #>
  [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
    'PSUseShouldProcessForStateChangingFunctions', '',
    Justification = 'Creates a PS object and does not modify system state'
  )]
  [CmdletBinding()]
  [OutputType([BrowserTheme.Palette])]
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

  # If no colors supplied, PrimaryRgb is black
  if (-not ($null -ne @($PrimaryRgb, $FrameBackgroundRgb, $ToolbarBackgroundRgb))) {
    $PrimaryRgb = 0, 0, 0
  }

  if ($PrimaryRgb) {
    $primaryColor = [BrowserTheme.Rgb]::FromChannels($PrimaryRgb)
  }
  if ($FrameBackgroundRgb) {
    $frameBackgroundColor = [BrowserTheme.Rgb]::FromChannels($FrameBackgroundRgb)
  }
  if ($ToolbarBackgroundRgb) {
    $toolbarBackgroundColor = [BrowserTheme.Rgb]::FromChannels($ToolbarBackgroundRgb)
  }
  return [BrowserTheme.Palette]::New(
    $primaryColor,
    $frameBackgroundColor,
    $toolbarBackgroundColor,
    { param($msg) Write-Debug $msg }
  )
}

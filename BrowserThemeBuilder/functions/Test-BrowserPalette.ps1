function Test-BrowserPalette {
  <#
  .DESCRIPTION
    Displays console preview of the browser color palette and prompts the user
    for whether they are satisfied.

  .PARAMETER Palette
    The browser color palette to test.

  .EXAMPLE
    PS C:\> Test-BrowserPalette (New-BrowserPalette -PrimaryRgb 231, 208, 74)
    Test Pikachu theme palette.
  #>
  [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
    'PSAvoidUsingWriteHost', '',
    Justification = "Cli feature that needs to write to console."
  )]
  [CmdletBinding()]
  [OutputType([bool])]
  param (
    [Parameter(Mandatory)]
    [BrowserThemeBuilder.ColorPalette]$Palette
  )

  $TAB = " tab {0:D} "
  $TAB_WIDTH = $TAB.Length - 4
  $CURRENT_TAB_SEP = "|"
  $NEW_TAB_ICON = " + "
  $WIN_ICONS = " - o x"
  $NAV_ICONS = " < > c"
  $MENU_ICON = "= "

  $termWidth = $Host.UI.RawUI.WindowSize.Width
  $availableWidth = $termWidth
  $availableWidth += - $NEW_TAB_ICON.Length - $WIN_ICONS.Length - 2 * $CURRENT_TAB_SEP.Length
  $tabCount = [Math]::Min(10, [Math]::Floor($availableWidth / $TAB_WIDTH))
  $availableWidth -= $tabCount * $TAB_WIDTH

  # If RGB term colors not supported or not wide enough, just continue
  if ($tabCount -le 0 -or -not (Write-RGB -Test)) {
    Write-Warning "Cannot show palette preview; windows too small or term doesn't support RGB"
    return $true
  }

  Write-Host # Style

  # Print tabs
  $currentTab = [Math]::Round($tabCount / 2) # Try to have current in the center
  for ($i = 0; $i -lt $tabCount; $i++) {
    $text = $TAB -f $i
    if ($i -eq $currentTab) {
      $text = "$CURRENT_TAB_SEP$text$CURRENT_TAB_SEP"
      $backgroundColor = $Palette.ToolbarBackground
    } else {
      $backgroundColor = $Palette.FrameBackground
    }
    Write-RGB $text -ForegroundColor $Palette.Primary -BackgroundColor $backgroundColor -NoNewline
  }

  # Print rest of first row
  $restOfFirstRow = $NEW_TAB_ICON + (" " * $availableWidth) + $WIN_ICONS
  Write-RGB $restOfFirstRow -ForegroundColor $Palette.Primary -BackgroundColor $Palette.FrameBackground

  # Print second row
  $availableWidth = $termWidth - $NAV_ICONS.Length - $MENU_ICON.Length
  $text = $NAV_ICONS + (" " * $availableWidth) + $MENU_ICON
  Write-RGB $text -ForegroundColor $Palette.Primary -BackgroundColor $Palette.ToolbarBackground

  $r = (Read-Host "`nPalette preview looks good? [y/N]").ToLower()
  return $r[0] -eq 'y'
}
# Source: https://www.powershellgallery.com/packages/Communary.ConsoleExtensions/1.0.52/Content/Functions%5CWrite-RGB.ps1
function Write-RGB {
  <#
  .SYNOPSIS
      Write to the console in 24-bit colors!
  .DESCRIPTION
      This function lets you write to the console using 24-bit color depth.
      You can specify colors using its RGB values.
  .EXAMPLE
      Write-RGB 'PowerShell rocks!'
      Will write the text using the default colors.
  .EXAMPLE
      Write-RGB 'PowerShell rocks!' -ForegroundColor ([rgb]::new(255,192,203))
      Will write the text in a pink foreground color.
  .EXAMPLE
      Write-RGB 'PowerShell rocks!' -ForegroundColor ([rgb]::new(255,192,203)) -BackgroundColor ([rgb]::new(128,128,0))
      Will write the text in a pink foreground color and an olive background color.
  .NOTES
      Author: Øyvind Kallstad
      Version: 1.0
      Date: 23.09.2016
  .LINK
      https://communary.net/
  #>
  [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
    'PSAvoidUsingWriteHost', $null,
    Justification="Cli feature that needs to write to console."
  )]
  [CmdletBinding()]
  param (
    # The text you want to write.
    [Parameter(Position = 0)]
    [string] $Text,
        
    # The foreground color of the text. Defaults to white.
    [Parameter(Position = 1)]
    [BrowserThemeBuilder.RgbColor] $ForegroundColor = [BrowserThemeBuilder.RgbColor]::new(255, 255, 255),
        
    # The background color of the text. Defaults to PowerShell Blue.
    [Parameter(Position = 2)]
    [BrowserThemeBuilder.RgbColor] $BackgroundColor = [BrowserThemeBuilder.RgbColor]::new(1, 36, 86),
        
    # No newline after the text.
    [Parameter()]
    [switch] $NoNewLine,

    # Test if it's even possible in your terminal
    [Parameter()]
    [switch] $Test
  )

  $isSupported = $PSVersionTable.PSVersion.Build -ge 14931

  if ($Test) {
    return $isSupported
  }
    
  if ($isSupported) {
    $escape = [char]27 + '['
    $resetAttributes = "$($escape)0m"
        
    $foreground = "$($escape)38;2;$($ForegroundColor.R);$($ForegroundColor.G);$($ForegroundColor.B)m"
    $background = "$($escape)48;2;$($BackgroundColor.R);$($BackgroundColor.G);$($BackgroundColor.B)m"
        
    Write-Host ($escape + $foreground + $background + $Text + $resetAttributes) -NoNewline:$NoNewLine
  } else {
    Write-Warning "This function will only work with build 14931 or above. Your build version is $($PSVersionTable.PSVersion.Build)"
  }
}
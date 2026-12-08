$script:ModuleRoot = $PSScriptRoot

# C# classes; see https://blog.danskingdom.com/How-and-where-to-properly-define-classes-and-enums-in-your-PowerShell-modules/
$classesFile = Get-Item -Path "$PSScriptRoot/internal/classes.cs"
if (
  -not ("BrowserThemeBuilder.RgbColor" -as [type]) # RgbColor is used as constant anchor
) { 
  Add-Type -Path $classesFile.FullName -ErrorAction Stop
}

foreach ($file in Get-ChildItem -Path "$PSScriptRoot/internal/functions" -Filter *.ps1 -Recurse) {
  . $file.FullName
}

foreach ($file in Get-ChildItem -Path "$PSScriptRoot/functions" -Filter *.ps1 -Recurse) {
  . $file.FullName
}

foreach ($file in Get-ChildItem -Path "$PSScriptRoot/internal/scripts" -Filter *.ps1 -Recurse) {
  . $file.FullName
}
param($Archive)
$ErrorActionPreference='Stop'
$importProject=Split-Path $PSScriptRoot -Parent
foreach($importFile in @('Import-MyCombatLogs.ps1','Import-MyCombatLogs.cjs','Watch-MyLogs.cjs','local-combat-log.cjs','coaching-delivery.cjs','lua-data.cjs','forever-dungeons.cjs')){
 [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($Archive,(Join-Path $PSScriptRoot $importFile),('ForeverCoaching/Helpers/tools/'+$importFile),[IO.Compression.CompressionLevel]::Optimal)|Out-Null
}
foreach($importLauncher in @('Import-MyLogs.cmd','Create-Import-Shortcut.cmd','Watch-MyLogs.cmd')){
 [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($Archive,(Join-Path $PSScriptRoot $importLauncher),('ForeverCoaching/Helpers/'+$importLauncher),[IO.Compression.CompressionLevel]::Optimal)|Out-Null
}
[IO.Compression.ZipFileExtensions]::CreateEntryFromFile($Archive,(Join-Path $importProject 'data/forever-dungeons.json'),'ForeverCoaching/Helpers/data/forever-dungeons.json',[IO.Compression.CompressionLevel]::Optimal)|Out-Null

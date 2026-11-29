[CmdletBinding()]
param([string]$GameRoot,[string]$File,[switch]$CreateShortcut)
$ErrorActionPreference='Stop'
if($CreateShortcut){
 $importHelper=Join-Path (Split-Path $PSScriptRoot -Parent) 'Import-MyLogs.cmd'
 $importHelper=(Resolve-Path -LiteralPath $importHelper).Path
 $importDesktop=[Environment]::GetFolderPath([Environment+SpecialFolder]::DesktopDirectory)
 if(-not $importDesktop -or -not (Test-Path -LiteralPath $importDesktop -PathType Container)){throw 'Windows desktop folder could not be found.'}
 $importShortcut=Join-Path $importDesktop 'Import Forever Logs.lnk'
 $importShell=New-Object -ComObject WScript.Shell
 $importLink=$importShell.CreateShortcut($importShortcut)
 if(Test-Path -LiteralPath $importShortcut){
  if($importLink.TargetPath -ne $importHelper -or $importLink.Arguments){throw 'A different shortcut already uses the name Import Forever Logs. Rename it and run setup again.'}
 }else{
  $importLink.TargetPath=$importHelper
  $importLink.Description='Import your latest WoW Forever combat log into Forever Coaching.'
  $importLink.WorkingDirectory=Split-Path $importHelper -Parent
  $importLink.Save()
 }
 Write-Output 'Use Import Forever Logs on your desktop after each run, then type /reload in WoW.'
 return
}
if(-not $GameRoot){
 $importCandidate=$PSScriptRoot
 for($importDepth=0;$importDepth -lt 7;$importDepth++){
  if((Test-Path -LiteralPath (Join-Path $importCandidate 'Logs')) -and (Test-Path -LiteralPath (Join-Path $importCandidate 'Interface\AddOns\ForeverCoaching'))){$GameRoot=$importCandidate;break}
  $importParent=Split-Path $importCandidate -Parent
  if(-not $importParent){break};$importCandidate=$importParent
 }
 if(-not $GameRoot){$GameRoot='D:\World of Warcraft\_forever_'}
}
$importNode=Get-Command node -ErrorAction SilentlyContinue
$importNodePath=if($importNode){$importNode.Source}else{Join-Path ${env:ProgramFiles} 'Microsoft Visual Studio\18\Community\MSBuild\Microsoft\VisualStudio\NodeJs\node.exe'}
if(-not (Test-Path -LiteralPath $importNodePath)){throw 'Node.js was not found. Install Node.js or add it to PATH.'}
$importArguments=@((Join-Path $PSScriptRoot 'Import-MyCombatLogs.cjs'),'--game-root',$GameRoot)
if($File){$importArguments+=@('--file',$File)}
& $importNodePath @importArguments
exit $LASTEXITCODE

[CmdletBinding()]
param([string]$GameRoot,[string]$File,[switch]$CreateShortcut,[switch]$Watch)
$ErrorActionPreference='Stop'
if($CreateShortcut){
 $importDesktop=[Environment]::GetFolderPath([Environment+SpecialFolder]::DesktopDirectory)
 if(-not $importDesktop -or -not (Test-Path -LiteralPath $importDesktop -PathType Container)){throw 'Windows desktop folder could not be found.'}
 $importShell=New-Object -ComObject WScript.Shell
 $importHelpers=[ordered]@{'Watch Forever Logs'='Watch-MyLogs.cmd';'Import Forever Logs'='Import-MyLogs.cmd'}
 foreach($importName in $importHelpers.Keys){
  $importHelper=Join-Path (Split-Path $PSScriptRoot -Parent) $importHelpers[$importName]
  $importHelper=(Resolve-Path -LiteralPath $importHelper).Path
  $importShortcut=Join-Path $importDesktop ($importName+'.lnk')
  $importLink=$importShell.CreateShortcut($importShortcut)
  if(Test-Path -LiteralPath $importShortcut){
   if($importLink.TargetPath -ne $importHelper -or $importLink.Arguments){throw "A different shortcut already uses the name $importName. Rename it and run setup again."}
  }else{
   $importLink.TargetPath=$importHelper
   $importLink.Description=$importName+' for Forever Coaching.'
   $importLink.WorkingDirectory=Split-Path $importHelper -Parent
   $importLink.Save()
  }
 }
 Write-Output 'Start Watch Forever Logs from your desktop before playing. Open My Logs and choose Load latest review after each run.'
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
$importScript=if($Watch){'Watch-MyLogs.cjs'}else{'Import-MyCombatLogs.cjs'}
$importArguments=@((Join-Path $PSScriptRoot $importScript),'--game-root',$GameRoot)
if($File){$importArguments+=@('--file',$File)}
& $importNodePath @importArguments
exit $LASTEXITCODE

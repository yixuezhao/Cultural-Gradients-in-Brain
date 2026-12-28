$ErrorActionPreference='Stop'
$package=Split-Path $PSScriptRoot -Parent
$app=New-Object -ComObject PowerPoint.Application
Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*_schematic.pptx' -Recurse | ForEach-Object {
 $file=$_
 $folder=$file.Directory.Parent.Name
 $out=Join-Path $package "validation\reproduced\$folder"
 New-Item -ItemType Directory -Force -Path $out | Out-Null
 $p=$app.Presentations.Open($file.FullName,-1,0,0)
 try {
  $height=[int](2000*$p.PageSetup.SlideHeight/$p.PageSetup.SlideWidth)
  $p.Slides.Item(1).Export((Join-Path $out ($file.BaseName+'.png')),'PNG',2000,$height)
 }finally{$p.Close()}
}

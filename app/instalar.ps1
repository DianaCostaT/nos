# Instalador do "Nós" (por usuário, sem precisar de administrador)
$ErrorActionPreference = 'Stop'
$src  = Split-Path -Parent $MyInvocation.MyCommand.Path
$dest = Join-Path $env:LOCALAPPDATA 'Nos'

Write-Host ''
Write-Host '  ♥  Instalando o Nós...' -ForegroundColor Magenta
Write-Host ''

New-Item -ItemType Directory -Force -Path $dest | Out-Null
Copy-Item (Join-Path $src 'Nos.html') $dest -Force
Copy-Item (Join-Path $src 'Nos.ico')  $dest -Force
Copy-Item (Join-Path $src 'desinstalar.ps1') $dest -Force

$candidatos = @(
  "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
  "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
  "$env:LOCALAPPDATA\Microsoft\Edge\Application\msedge.exe",
  "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
  "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
  "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe"
)
$navegador = $candidatos | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if (-not $navegador) {
  Write-Host 'Não encontrei o Microsoft Edge nem o Google Chrome. Instale um deles e rode de novo.' -ForegroundColor Red
  Read-Host 'Pressione Enter para sair'; exit 1
}

$url  = 'file:///' + ((Join-Path $dest 'Nos.html') -replace '\\', '/')
$argumentos = "--app=`"$url`" --user-data-dir=`"$dest\perfil`" --no-first-run --no-default-browser-check --window-size=980,720"
$shell = New-Object -ComObject WScript.Shell

function Criar-Atalho([string]$caminho) {
  $l = $shell.CreateShortcut($caminho)
  $l.TargetPath = $navegador
  $l.Arguments = $argumentos
  $l.IconLocation = "$dest\Nos.ico,0"
  $l.WorkingDirectory = $dest
  $l.Description = 'Nós - mensagens só entre nós dois'
  $l.Save()
}

Criar-Atalho (Join-Path ([Environment]::GetFolderPath('Desktop'))  'Nós.lnk')
Criar-Atalho (Join-Path ([Environment]::GetFolderPath('Programs')) 'Nós.lnk')
Write-Host '  ✓ Atalhos criados na Área de Trabalho e no Menu Iniciar' -ForegroundColor Green

$r = Read-Host '  Abrir o Nós automaticamente quando o Windows ligar? (recomendado) [S/N]'
if ($r -notmatch '^[nN]') {
  Criar-Atalho (Join-Path ([Environment]::GetFolderPath('Startup')) 'Nós.lnk')
  Write-Host '  ✓ Vai abrir junto com o Windows' -ForegroundColor Green
}

Write-Host ''
Write-Host '  Pronto! Abrindo o Nós...' -ForegroundColor Magenta
Start-Process -FilePath $navegador -ArgumentList $argumentos
Start-Sleep -Seconds 2

#Requires -RunAsAdministrator
<#
.SYNOPSIS
  Compartilha na rede uma impressora ligada por USB neste PC (rodar no PC da impressora).

.DESCRIPTION
  1. Liga os servicos de impressao e de compartilhamento (Spooler, LanmanServer)
  2. Libera o firewall para "Compartilhamento de Arquivos e Impressoras"
  3. Muda a rede ativa de Publica para Privada
  4. Cria um usuario local dedicado COM SENHA (o Windows bloqueia logon de rede com senha em branco)
  5. Compartilha a impressora com um nome simples

  A senha e digitada na hora. Nunca a grave neste arquivo nem no Git.

.EXAMPLE
  .\compartilhar-impressora-usb.ps1 -PrinterName "HP LaserJet Pro MFP M125-M126 PCLmS" -ShareName "HP_M125"

.EXAMPLE
  .\compartilhar-impressora-usb.ps1 -PrinterName "HP LaserJet Pro MFP M125-M126 PCLmS" -ShareName "HP_M125" -ResetPassword
#>
param(
    [Parameter(Mandatory = $true)]
    [string]$PrinterName,

    [string]$ShareName = "HP_M125",
    [string]$UserName = "impressora",
    [switch]$ResetPassword
)

$ErrorActionPreference = "Stop"

Write-Host "== 1/5 Servicos de impressao e compartilhamento ==" -ForegroundColor Cyan
Set-Service -Name LanmanServer -StartupType Automatic
Set-Service -Name Spooler -StartupType Automatic
Start-Service -Name Spooler, LanmanServer

Write-Host "== 2/5 Firewall (Compartilhamento de Arquivos e Impressoras) ==" -ForegroundColor Cyan
# O grupo e identificado por ID, entao funciona em Windows em qualquer idioma
Get-NetFirewallRule -Group "@FirewallAPI.dll,-32752" | Set-NetFirewallRule -Enabled True -Profile Any

Write-Host "== 3/5 Perfil de rede ==" -ForegroundColor Cyan
Get-NetConnectionProfile | Where-Object { $_.NetworkCategory -eq "Public" } |
    Set-NetConnectionProfile -NetworkCategory Private
Get-NetConnectionProfile | Format-Table Name, NetworkCategory

Write-Host "== 4/5 Usuario dedicado '$UserName' ==" -ForegroundColor Cyan
$usuario = Get-LocalUser -Name $UserName -ErrorAction SilentlyContinue
if (-not $usuario) {
    $senha = Read-Host "Defina a senha do usuario $UserName" -AsSecureString
    New-LocalUser -Name $UserName -Password $senha -PasswordNeverExpires -UserMayNotChangePassword `
        -Description "Acesso a impressora compartilhada" | Out-Null
    # S-1-5-32-545 = grupo Usuarios (Users), independente do idioma do Windows
    Get-LocalGroup -SID "S-1-5-32-545" | Add-LocalGroupMember -Member $UserName
    Write-Host "Usuario criado." -ForegroundColor Green
}
elseif ($ResetPassword) {
    $senha = Read-Host "Nova senha do usuario $UserName" -AsSecureString
    Set-LocalUser -Name $UserName -Password $senha
    Write-Host "Senha trocada." -ForegroundColor Green
}
else {
    Write-Host "Usuario ja existe (use -ResetPassword para trocar a senha)." -ForegroundColor Yellow
}
Enable-LocalUser -Name $UserName

Write-Host "== 5/5 Compartilhando a impressora ==" -ForegroundColor Cyan
$impressora = Get-Printer -Name $PrinterName -ErrorAction SilentlyContinue
if (-not $impressora) {
    Write-Host "Impressora '$PrinterName' nao encontrada. Impressoras locais disponiveis:" -ForegroundColor Red
    Get-Printer | Where-Object { $_.Name -notlike "\\*" } | Format-Table Name, PortName
    throw "Informe o nome exato em -PrinterName."
}
Set-Printer -Name $PrinterName -Shared $true -ShareName $ShareName

Write-Host ""
Write-Host "=== RESULTADO ===" -ForegroundColor Green
Get-Printer -Name $PrinterName | Format-Table Name, Shared, ShareName
$nomePc = $env:COMPUTERNAME
$ips = (Get-NetIPAddress -AddressFamily IPv4 |
    Where-Object { $_.IPAddress -notlike "169.*" -and $_.IPAddress -ne "127.0.0.1" }).IPAddress
Write-Host "PC da impressora : $nomePc"
Write-Host "IP(s)            : $($ips -join ', ')"
Write-Host "Usuario de rede  : $nomePc\$UserName"
foreach ($ip in $ips) { Write-Host "Caminho          : \\$ip\$ShareName" }
Write-Host ""
Write-Host "Proximo passo: nos outros PCs rode conectar-impressora-compartilhada.ps1"
Write-Host "Lembre de reservar o IP deste PC no roteador e de desativar a suspensao."

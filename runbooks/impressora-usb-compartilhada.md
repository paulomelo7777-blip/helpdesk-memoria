# Runbook: impressora USB compartilhada na rede (sem servidor)

Quando usar: uma impressora está ligada por USB em um PC e os outros PCs da rede precisam imprimir nela.

Última revisão: 04/11/2026 (caso HP LaserJet Pro MFP M125-M126 PCLmS).

## Pré-requisitos

- PC da impressora ligado, com a impressora instalada e imprimindo local.
- Todos os PCs na mesma rede/sub-rede (ex.: 192.168.1.x).
- Acesso de administrador no PC da impressora e nos clientes.

## Passo 1: no PC da impressora

PowerShell como administrador:

```powershell
.\scripts\compartilhar-impressora-usb.ps1 -PrinterName "NOME EXATO DA IMPRESSORA" -ShareName "HP_M125"
```

O script liga os serviços, libera o firewall, deixa a rede Privada, cria o usuário `impressora` (pede a senha na hora) e compartilha a impressora. No final mostra o **nome do PC**, o **IP** e o **caminho** `\\IP\HP_M125`.

Anote a senha em local seguro (gerenciador de senhas). **Nunca** grave a senha no Git.

## Passo 2: em cada PC cliente

```powershell
.\scripts\conectar-impressora-compartilhada.ps1 -Servidor 192.168.1.40 -NomePc DESKTOP-HC3MDJ2 -ShareName HP_M125
```

Faça uma página de teste: Configurações > Impressoras e scanners > a impressora > Gerenciar > Imprimir uma página de teste.

Manual (sem script): `net use \\IP\HP_M125 /user:NOMEPC\impressora *`, depois `Add-Printer -ConnectionName "\\IP\HP_M125"`.

## Diagnóstico por sintoma

| Sintoma | Causa provável | Solução |
|---|---|---|
| "O Windows não pode acessar \\NOME\..." | Nome do PC errado ou não resolve | Rodar `hostname` no PC da impressora e usar o **IP** no caminho |
| "Restrições de conta estão impedindo a entrada deste usuário" | Login de rede com conta **sem senha** (política do Windows bloqueia senha em branco) | Criar usuário dedicado com senha e conectar com `NOMEPC\usuario` via `net use` |
| Não abre a janela pedindo a senha | O Windows tenta entrar com o usuário do cliente antes de perguntar | Gravar a credencial antes: `net use` com `/user:` ou `cmdkey /add` |
| Erro 1326 | Usuário ou senha incorretos | Trocar a senha no PC da impressora: `Set-LocalUser -Name impressora -Password (Read-Host -AsSecureString)` |
| Botão "Compartilhar esta impressora" cinza | Janela é de uma conexão de rede (`\\PC\...`), não da impressora local | Mexer na impressora local (porta USB), ou usar o script / `Set-Printer -Shared $true` |
| `Test-NetConnection IP -Port 445` = False | Firewall, rede Pública ou sub-redes diferentes | Rede Privada, firewall liberado, confirmar mesma sub-rede |
| 0x0000011b / 0x00000709 / 0x00000bcb | Atualização de segurança do Windows | Conferir driver; alternativa: porta local apontando para o caminho de rede |

## Boas práticas

- **Reservar o IP** do PC da impressora no roteador (DHCP) para o caminho não mudar.
- Desativar suspensão no PC da impressora (a impressão só funciona com ele ligado).
- Usar um usuário dedicado (`impressora`), nunca a conta pessoal de alguém.
- Não desativar a política "Contas: limitar o uso de senhas em branco": o correto é ter senha.
- Remover conexões antigas quebradas: `Remove-Printer -Name "\\NOMEANTIGO\..."`.

## Reverter

No PC da impressora:

```powershell
Set-Printer -Name "NOME EXATO DA IMPRESSORA" -Shared $false
Remove-LocalUser -Name impressora
```

Nos clientes: `Remove-Printer -Name "\\IP\HP_M125"` e `cmdkey /delete:IP`.

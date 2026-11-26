# Chamado 04/11/2026: compartilhar impressora HP M125 ligada por USB

- **Unidade:** (preencher)
- **Equipamento:** HP LaserJet Pro MFP M125-M126 PCLmS, ligada por USB no PC **DESKTOP-HC3MDJ2** (192.168.1.40)
- **Ambiente:** sem servidor; rede 192.168.1.x; os demais PCs precisam imprimir por esse PC
- **Status:** resolvido (cliente conectou e abriu a fila da impressora)
- **Runbook:** [impressora-usb-compartilhada](../runbooks/impressora-usb-compartilhada.md)

## Resumo

A impressora estava só no PC da USB. Compartilhamos ela como `HP_M125`, mas os outros PCs davam "Restrições de conta" porque o PC da impressora não tinha senha. Criamos o usuário local `impressora` com senha, conectamos pelo Executar e a fila abriu.

## Linha do tempo

1. Passamos o caminho `\\DESKTOP-7LLUOQQ\...`, mas esse era **outro PC**. O erro "O Windows não pode acessar" veio de nome errado, não da impressora.
2. O PC onde rodamos os comandos era o DESKTOP-HC3MDJ2. Havia nele uma conexão antiga `\\DESKTOP-7LLUOQQ\...` (ShareName antigo), que foi ignorada.
3. O botão "Compartilhar esta impressora" estava cinza porque a janela aberta era de uma impressora de **rede** (conexão), não da local.
4. Rodamos o script de compartilhamento como administrador: serviços, firewall e `Set-Printer -Shared $true -ShareName HP_M125`. A tabela passou a mostrar `Shared True`.
5. Rede mudada para Privada.
6. Cliente em `\\192.168.1.40\HP_M125` deu: *"Restrições de conta estão impedindo a entrada deste usuário... senhas em branco não são permitidas"*.
7. Criado o usuário local `impressora` com senha; a primeira senha foi digitada errada e trocada com `Set-LocalUser`.
8. O Windows não abria a janela de login (tentava o usuário do cliente). Resolvido com `net use \\192.168.1.40\HP_M125 /user:DESKTOP-HC3MDJ2\impressora *`.
9. Pelo Executar, abriu a fila "HP LaserJet Pro MFP M125-M126 PCLmS em 192.168.1.40".

## Causa raiz

O Windows não permite logon de rede com conta sem senha (política de senhas em branco). Os PCs clientes tentavam entrar com contas sem senha.

## Solução aplicada

- PC da impressora: usuário dedicado `impressora` com senha, compartilhamento `HP_M125`, firewall liberado, rede Privada.
- Clientes: login `DESKTOP-HC3MDJ2\impressora` gravado com `net use` / `cmdkey`, impressora adicionada por `\\192.168.1.40\HP_M125`.

## Pendências

- Reservar o IP 192.168.1.40 no roteador.
- Desativar suspensão no DESKTOP-HC3MDJ2.
- Repetir a conexão nos demais PCs da unidade.
- Guardar a senha do usuário `impressora` em local seguro (não no Git).

## Lições

- Antes de passar um caminho de rede, rodar `hostname` no PC que tem a impressora.
- Janela de propriedades com opção cinza: conferir se é impressora local ou conexão de rede.
- "Restrições de conta" em compartilhamento = conta sem senha. Criar usuário dedicado, não desligar a política.

## Arquivos

- `scripts/compartilhar-impressora-usb.ps1` (no PC da impressora)
- `scripts/conectar-impressora-compartilhada.ps1` (nos clientes)

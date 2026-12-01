# Ambiente local de desenvolvimento

Esta página descreve o ambiente usado na preparação do AfterLife. Os nomes da
máquina virtual, utilizadores e portas são exemplos de configuração: devem ser
adaptados ao computador de quem executar o projeto.

O frontend e a API são desenvolvidos no Windows. A base de dados está no Ubuntu
Server, numa máquina virtual VirtualBox. Nesta fase, a API ainda não consulta o
MySQL e pode ser executada sem a máquina virtual.

## Configuração usada na preparação

- Máquina virtual: `AfterLife-Dev`.
- Recursos atribuídos: 2 GB de RAM e 1 CPU virtual.
- Sistema convidado: Ubuntu Server.
- Base de dados: MySQL Community Server 8.0.46.
- Base de desenvolvimento: `afterlife_dev`, com texto `utf8mb4`.
- Cliente gráfico no Windows: MySQL Workbench.

Estes recursos descrevem a configuração testada; não representam um requisito
de produção nem uma estimativa de capacidade para alojar utilizadores reais.

## Ligação do Workbench por SSH

```text
Windows: MySQL Workbench
  → SSH em 127.0.0.1:2222
  → Ubuntu: SSH na porta 22
  → Ubuntu: MySQL em 127.0.0.1:3306
```

| Campo | Valor de exemplo |
| --- | --- |
| Ligação no Workbench | `AfterLife - Ubuntu via SSH` |
| Método | Standard TCP/IP over SSH |
| SSH Hostname | `127.0.0.1:2222` |
| SSH Username | `<utilizador-ubuntu>` |
| MySQL Hostname | `127.0.0.1` |
| MySQL Server Port | `3306` |
| MySQL Username | `afterlife_dev` |
| Default Schema | `afterlife_dev` |

Substituir `<utilizador-ubuntu>` pelo utilizador criado na respetiva VM.
As credenciais SSH e MySQL são distintas e não estão incluídas no repositório.
No computador usado na preparação, foram guardadas cifradas no perfil local do
Windows; essa configuração não é transferida ao clonar o projeto.

A VM deve estar ligada antes de abrir esta ligação. O encaminhamento da porta
SSH usado na preparação está limitado ao próprio Windows (`127.0.0.1`). A porta
MySQL não é encaminhada para o Windows nem exposta à Internet.

## Estado verificado

Em 28 de novembro de 2026, a ligação Workbench → SSH → MySQL foi confirmada com
uma consulta de teste. Em 30 de novembro, foram criadas as tabelas `families` e
`people`; os 24 testes de integridade passaram. Os exemplos foram anulados por
transação e as duas tabelas ficaram sem registos.

O [guia SQL 01](SQL_LESSON_01.md) explica a criação e o exercício repetível. Numa
base nova, o script de criação deve ser aplicado uma vez. Numa base já preparada,
verificar as tabelas antes de executar DDL.

## Ficheiros locais e controlo de versões

O `.gitignore` exclui credenciais comuns, dependências, ficheiros compilados,
imagens da VM e diretórios de dados privados. Os scripts de desenvolvimento em
`database/scripts/` fazem parte do repositório. As cópias de segurança devem ficar
fora do histórico Git; o diretório `backups/` está excluído.

O adaptador de testes existente em `.local/` depende do computador onde foi
preparado e não é distribuído no repositório. O
[guia dos testes](../database/tests/README.md) descreve o contrato necessário
para fornecer um adaptador noutro ambiente.

O Git guarda versões do código e da documentação. As cópias de segurança da
base de dados e dos futuros ficheiros enviados pelos utilizadores precisarão
de um processo próprio.

Em 1 de dezembro de 2026 foram acrescentadas users e family_memberships; os 35 novos testes passaram. Ver o [guia SQL 02](SQL_LESSON_02.md).

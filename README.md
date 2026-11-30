# AfterLife

Plataforma gratuita para preservar memórias, histórias de vida e relações
familiares para as gerações futuras.

O projeto está na fase de preparação, com os projetos base Angular e ASP.NET Core.
O desenvolvimento é feito em etapas pequenas, com explicações e SQL manual
antes da utilização de Entity Framework Core. Ainda não existem funcionalidades
de contas, árvores familiares ou memórias.

## Estado confirmado em 28 de novembro de 2026

- VirtualBox instalado no Windows.
- Ubuntu Server instalado na máquina virtual `AfterLife-Dev`.
- Máquina virtual configurada com 2 GB de RAM e 1 CPU virtual.
- MySQL Community Server instalado e em execução no Ubuntu.
- Ligação `AfterLife - Ubuntu via SSH` testada no MySQL Workbench.
- Base de dados `afterlife_dev` criada com `utf8mb4`.
- Consulta de teste concluída com `connection_ok = 1`.
- Frontend Angular 22.2.7 criado e compilado em modo de produção.
- SDK .NET 10.0.404 instalado; solução ASP.NET Core compilada sem avisos ou erros.
- API local testada: `GET /health` devolveu HTTP 200 com `status: ok`.
- Página inicial verificada no navegador, em ecrã largo e em tamanho de telemóvel.

Em **30 de novembro de 2026**, foram criadas as tabelas `families` e `people`.
Os 24 testes de integridade passaram e o exercício com `JOIN` foi confirmado.
Os dados fictícios foram anulados; as duas tabelas ficaram vazias.
Ver o [guia SQL 01](docs/SQL_LESSON_01.md).

## Organização

```text
AfterLife/
├── frontend/
│   └── afterlife-web/             # Página inicial Angular
├── backend/
│   ├── AfterLife.Api/             # API ASP.NET Core com endpoint /health
│   ├── AfterLife.Domain/          # Futuras entidades e regras de negócio
│   ├── AfterLife.Infrastructure/  # Futuro acesso a dados e serviços externos
│   └── AfterLife.slnx            # Solução que reúne os três projetos .NET
├── database/
│   ├── scripts/                   # SQL escrito e estudado manualmente
│   └── migrations/                # Alterações do esquema, numa fase posterior
├── infrastructure/               # Documentação e configuração do ambiente
├── docs/                         # Decisões, modelo de dados e aprendizagem
└── README.md
```

Os ficheiros `.gitkeep` apenas permitem guardar as pastas ainda vazias no Git.

## Executar os projetos

Seguir o [guia de execução e aprendizagem](docs/GETTING_STARTED.md).
O frontend usa `http://127.0.0.1:4200` e a API usa `http://127.0.0.1:5080/health`.
Nesta etapa, ambos funcionam sem a VM: a ligação da API ao MySQL será feita depois
de desenharmos e testarmos as primeiras tabelas.

## Ligação ao ambiente de desenvolvimento

O frontend e a API são desenvolvidos no Windows. A base de dados está no Ubuntu.
O Workbench chega ao MySQL através de um túnel SSH:

```text
Windows: MySQL Workbench
  → SSH em 127.0.0.1:2222
  → Ubuntu: SSH na porta 22
  → Ubuntu: MySQL em 127.0.0.1:3306
```

| Campo | Valor |
| --- | --- |
| Ligação no Workbench | `AfterLife - Ubuntu via SSH` |
| Método | Standard TCP/IP over SSH |
| SSH Hostname | `127.0.0.1:2222` |
| SSH Username | `ndngarcez` |
| MySQL Hostname | `127.0.0.1` |
| MySQL Server Port | `3306` |
| MySQL Username | `afterlife_dev` |
| Default Schema | `afterlife_dev` |

A máquina virtual deve estar ligada antes de abrir a ligação no Workbench.
A porta SSH encaminhada está limitada ao próprio Windows (`127.0.0.1`).
A porta MySQL não é encaminhada para o Windows nem exposta à Internet.

As credenciais SSH e MySQL foram guardadas cifradas no perfil local do Windows,
fora deste repositório. São palavras-passe diferentes. Não as incluir no código,
nos scripts SQL, em capturas de ecrã ou em commits.

## Como trabalhamos

- Comunicar e documentar em português de Portugal; usar identificadores em inglês.
- Explicar e verificar cada etapa antes de avançar.
- Utilizar dados fictícios nos exemplos e testes.
- Manter os dados privados por defeito.
- Desenhar o modelo entidade-relacionamento antes de criar tabelas.
- Escrever e compreender o SQL antes de automatizar o esquema.
- Adiar IA, clonagem de voz e avatares para fases futuras.

## Controlo de versões

Este diretório tem um repositório Git próprio. O Git guarda versões dos ficheiros
do projeto; não faz cópias de segurança da base de dados nem da máquina virtual.
O `.gitignore` exclui credenciais comuns, dependências, ficheiros compilados,
imagens da máquina virtual e diretórios de dados privados.

Os scripts SQL de desenvolvimento em `database/scripts/` devem ser versionados.
As cópias de segurança devem ficar num diretório `backups/`, excluído do Git.
Antes de cada commit, rever os ficheiros com `git status` e as alterações com
`git diff` (ou `git diff --cached` para alterações já preparadas).

O projeto permanece local. Ainda não existe um repositório remoto configurado.

## Próximas etapas

O [primeiro modelo da base de dados](docs/DATA_MODEL.md) está documentado,
com um diagrama, campos e exemplos fictícios. `families` e `people` já existem;
as regras de acesso e de genealogia serão implementadas nas próximas etapas.

1. Praticar PK, FK, `INSERT`, `JOIN` e `ROLLBACK` com o guia SQL 01.
2. Desenvolver contas e permissões de acesso às famílias.
3. Acrescentar relações familiares e memórias, com testes de integridade.
4. Ligar a API à base de dados e desenvolver uma funcionalidade de cada vez.

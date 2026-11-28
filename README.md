# AfterLife

Plataforma gratuita para preservar memórias, histórias de vida e relações
familiares para as gerações futuras.

O projeto está na fase de preparação. A aplicação ainda não foi criada.
O desenvolvimento será feito em etapas pequenas, com explicações e SQL manual
antes da utilização de Entity Framework Core.

## Estado confirmado em 28 de novembro de 2026

- VirtualBox instalado no Windows.
- Ubuntu Server instalado na máquina virtual `AfterLife-Dev`.
- Máquina virtual configurada com 2 GB de RAM e 1 CPU virtual.
- MySQL Community Server instalado e em execução no Ubuntu.
- Ligação `AfterLife - Ubuntu via SSH` testada no MySQL Workbench.
- Base de dados `afterlife_dev` criada com `utf8mb4`, ainda sem tabelas.
- Consulta de teste concluída com `connection_ok = 1`.

## Organização

```text
AfterLife/
├── frontend/
│   └── afterlife-web/             # Futura aplicação Angular
├── backend/
│   ├── AfterLife.Api/             # Futura API ASP.NET Core
│   ├── AfterLife.Domain/          # Futuras entidades e regras de negócio
│   └── AfterLife.Infrastructure/  # Futuro acesso a dados e serviços externos
├── database/
│   ├── scripts/                   # SQL escrito e estudado manualmente
│   └── migrations/                # Alterações do esquema, numa fase posterior
├── infrastructure/               # Documentação e configuração do ambiente
├── docs/                         # Decisões, modelo de dados e aprendizagem
└── README.md
```

Os ficheiros `.gitkeep` apenas permitem guardar pastas vazias no Git.
Ainda não existem projetos Angular ou ASP.NET Core nestas pastas.

## Ligação ao ambiente de desenvolvimento

O frontend e a API serão desenvolvidos no Windows. A base de dados está no Ubuntu.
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

1. Verificar as ferramentas Angular e .NET e criar apenas os projetos base.
2. Desenhar o primeiro modelo entidade-relacionamento do AfterLife.
3. Criar e testar as primeiras tabelas com SQL manual.
4. Ligar a API à base de dados e desenvolver uma funcionalidade de cada vez.

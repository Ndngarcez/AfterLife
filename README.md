# AfterLife

[![AfterLife CI](https://github.com/Ndngarcez/AfterLife/actions/workflows/ci.yml/badge.svg)](https://github.com/Ndngarcez/AfterLife/actions/workflows/ci.yml)

Projeto para construir uma plataforma gratuita de preservação de histórias de
vida, memórias e relações familiares para as gerações futuras.

**Estado: em desenvolvimento inicial.** O repositório contém uma página de
apresentação Angular, uma API ASP.NET Core e as primeiras tabelas MySQL.
Já é possível criar uma conta local e guardar uma mensagem privada em texto.
A árvore genealógica, os anexos e a disponibilização após falecimento ainda
não estão implementados. Esta versão não está preparada para publicação online.

## Tecnologias

O espaço `/minha-mensagem` permite registar uma conta, entrar, guardar e editar
uma mensagem por conta, pré-visualizar e terminar sessão. Usa ASP.NET Core
Identity e SQLite local, separado das tabelas MySQL de estudo. O servidor
verifica a sessão e a autoria, protege os pedidos de escrita contra CSRF e
recusa alterações com uma revisão desatualizada. O texto não é enviado a
familiares nem disponibilizado pela contagem decrescente.
Consultar [mensagens privadas locais](docs/PRIVATE_MESSAGES.md) para execução,
limites de segurança, localização dos dados e testes.

A página `/ultima-mensagem` apresenta o conceito «A Minha Última Mensagem»,
acessível pela página inicial. Inclui um cartão reservado, uma contagem
ilustrativa fixa e a pré-visualização de um texto fictício. Não guarda dados,
não agenda cerimónias nem implementa acesso privado. Áudio, vídeo, confirmação
de falecimento, pessoas de confiança e reprodução sincronizada são apenas
funcionalidades planeadas.

O GitHub Actions compila o Angular e a API, verifica os exemplos e testa a
comunicação HTTP em cada alteração de `main` e pull request para essa branch.
Esta verificação não publica o site nem usa a base de dados local.

Os comandos `npm run test:demo` e `npm run test:api`, na pasta do frontend,
verificam a consistência dos exemplos, a rejeição de respostas inválidas e a
comunicação HTTP. São oito testes; os quatro de integração exigem ambos os
servidores locais ativos.
`npm run test:private` inicia a API compilada na porta 5081 com uma base temporária,
testa contas, isolamento, CSRF, concorrência e persistência após reinício, e
elimina apenas os seus dados temporários no fim. Não usa a base pessoal.

A demonstração permite carregar os relatos fictícios pela API em «Origem dos
exemplos». O endpoint `GET /api/demo/memories` lê apenas o ficheiro de demonstração
`backend/AfterLife.Api/Data/demo-memories.json`, sem consultar MySQL. Os exemplos
locais são mantidos se o pedido falhar. Ao atualizar o conteúdo fictício, manter
esse ficheiro alinhado com `frontend/afterlife-web/src/app/demo-memories.ts`.

`GET /api/demo/memories/{id}` devolve uma memória individual. Identificadores
inteiros inexistentes devolvem HTTP 404 com uma resposta Problem Details.
As páginas `/memorias/{id}` carregam estes relatos pela API, com regresso à
demonstração e mensagens para memória inexistente ou servidor indisponível.
Se a ligação falhar, «Tentar novamente» volta a pedir o relato e a lista de
navegação, sem atualizar a página inteira. O botão não aparece para HTTP 404.
As páginas permitem avançar e recuar entre relatos por ordem cronológica,
usando a lista recebida da API, e indicam a posição na sequência.
O título do separador mostra o nome do relato e acompanha os estados de
carregamento e erro, sem manter o nome da história anterior.
Ao regressar à lista, a pesquisa, os filtros, a vista e a ordenação mantêm-se
durante a navegação. Este estado fica apenas em memória e é reposto ao atualizar
a página; não é guardado em cookies nem enviado ao servidor.

Endereços desconhecidos apresentam uma página «Página não encontrada», com
ligações para o início e para a demonstração. O título do separador acompanha
a navegação. Esta página é tratada pelo Angular; não altera o estado HTTP
devolvido pelo servidor que aloja o frontend.

| Área | Tecnologias |
| --- | --- |
| Frontend | Angular 22, TypeScript, HTML e CSS |
| Backend | C#, ASP.NET Core 10 |
| Base de dados | SQLite / EF Core para mensagens privadas locais; MySQL 8 para o modelo familiar em estudo |
| Desenvolvimento | Git, PowerShell, MySQL Workbench |
| Ambiente local | Windows e Ubuntu Server em VirtualBox, com acesso MySQL por SSH |

## O que já está implementado

- Contas locais e mensagem privada em texto, com ASP.NET Core Identity,
  proteção do conteúdo no servidor e controlo de concorrência na gravação.

- Página inicial em português, responsiva e com navegação entre secções.
- Demonstração interativa com três memórias fictícias, filtros por categoria
  e pesquisa por pessoa, título, texto ou ano (com ou sem acentos),
  sem recolha de dados ou ligação à base de dados.
- Leitura expandida dos relatos fictícios, com narrador, ano e origem do conteúdo;
  a pesquisa também encontra palavras no relato completo.
- Alternância entre cartões e linha do tempo, com ordenação cronológica nos dois
  sentidos, preservando a pesquisa e os filtros selecionados.
- Perfis fictícios da família de exemplo, com biografias e seleção das memórias
  por narrador, combinada com pesquisa e categoria.
- Endpoint `GET /health`, que confirma que a API está a responder.
- Modelo entidade-relacionamento documentado para contas, famílias, pessoas e memórias.
- Tabelas `families`, `people`, `users` e `family_memberships`, com chaves primárias, estrangeiras e restrições de integridade.
- Exercício SQL com `INSERT`, `JOIN` e `ROLLBACK`, usando dados fictícios.
- 24 testes de famílias/pessoas e 35 testes de contas/membros no MySQL.
- Teste de duas revogações simultâneas, com bloqueio na família e preservação
  do último proprietário no protocolo experimental descrito no [guia SQL 03](docs/SQL_LESSON_03.md).
- Exercício validado de mudanças de papel e desativação de contas em várias
  famílias, com sete verificações sequenciais no [guia SQL 04](docs/SQL_LESSON_04.md).
- Vista SQL `active_family_owners` que centraliza a identificação de proprietários
  ativos, reutilizada pelo exercício de contas e pelo teste de concorrência.

O frontend já verifica a API local através de `/api/health`, na opção «Ligação
ao servidor local» do estado do projeto. O servidor de desenvolvimento Angular
encaminha esse pedido para a API. A demonstração funciona mesmo com a API desligada.
Os endpoints `/health` e `/api/health` não consultam o MySQL; a ligação entre a API
e a base de dados será desenvolvida numa etapa posterior.

## Decisões de implementação

O desenvolvimento começa pelo modelo relacional e por SQL escrito manualmente,
antes da integração de Entity Framework Core. As regras já implementadas podem
ser consultadas diretamente nos [scripts SQL](database/scripts/001_create_families_people.sql)
e nos [testes de integridade](database/tests/Test-FamiliesPeople.ps1).

O modelo distingue contas de acesso dos perfis das pessoas representadas na
árvore. Também prevê permissões por família e referências para as memórias,
distinguindo recordações pessoais de relatos acompanhados por fontes. Essas
funcionalidades estão descritas no [modelo de dados](docs/DATA_MODEL.md) e ainda
não estão implementadas na aplicação.

## Executar localmente

Consultar o [guia de execução](docs/GETTING_STARTED.md) para os pré-requisitos
e os comandos completos. O projeto usa Node.js 24 e o SDK .NET indicado em
`global.json`.

| Componente | Endereço local |
| --- | --- |
| Frontend Angular | `http://127.0.0.1:4200` |
| Verificação da API | `http://127.0.0.1:5080/health` |

Os dois projetos podem ser executados sem a máquina virtual nesta fase.
Para os exercícios SQL, consultar a [configuração do ambiente MySQL](docs/LOCAL_ENVIRONMENT.md)
e o [guia SQL 01](docs/SQL_LESSON_01.md).

## Validação realizada

Na preparação inicial, as compilações Angular de produção e .NET em Release
terminaram sem avisos ou erros. A página foi verificada no navegador em ecrã
largo e em tamanho de telemóvel; o endpoint `/health` devolveu HTTP 200.

Em **30 de novembro de 2026**, os 24 testes passaram no MySQL 8.0.46. Foram
verificados, entre outros casos, integridade referencial, datas inválidas,
estados de vida, Unicode e valores por defeito. Os dados fictícios foram
anulados no fim das transações. Os detalhes e o contrato do adaptador de testes
estão no [guia dos testes](database/tests/README.md).

Estas verificações cobrem a estrutura atual; ainda não existem testes de
autenticação, permissões ou genealogia, cujas funcionalidades estão por desenvolver.

## Organização do repositório

```text
frontend/afterlife-web/           Página inicial Angular
backend/AfterLife.Api/            API ASP.NET Core
backend/AfterLife.Domain/         Estrutura para futuras entidades e regras
backend/AfterLife.Infrastructure/ Estrutura para futuro acesso a dados
backend/AfterLife.slnx            Solução .NET
database/scripts/                Criação de tabelas e exercícios SQL
database/tests/                  Testes de integridade no MySQL
docs/                            Modelo, decisões e guias de execução
infrastructure/                  Preparação do ambiente local
```

Domain e Infrastructure ainda não contêm classes de negócio ou acesso a dados.
Credenciais, imagens da máquina virtual, dependências e resultados de compilação
estão excluídos do Git.

## Próximas etapas

1. Implementar a regra do proprietário ativo e a autorização; as estruturas SQL de contas e membros já existem.
2. Implementar relações familiares, incluindo a prevenção de ciclos genealógicos.
3. Acrescentar memórias, anexos e fontes, com validações e testes.
4. Ligar a API ao MySQL e integrar as funcionalidades no frontend.

A visão de longo prazo inclui representações digitais apoiadas em informação
documentada, distinguindo factos e interpretações. IA, clonagem de voz e avatares
ficam fora da primeira versão.

A [segunda etapa SQL](docs/SQL_LESSON_02.md), validada em 1 de dezembro de 2026, acrescenta contas sem credenciais, participações por família e consultas de membros ativos. O login e a autorização continuam por implementar.

# Executar os projetos base

Esta etapa prepara o frontend Angular e a API ASP.NET Core no Windows.
Já existem contas locais e uma mensagem privada em texto por conta, persistidas
em SQLite. Ainda não existem árvores familiares, anexos ou ligação da API ao MySQL.
O modelo MySQL continua a ser estudado através de SQL manual. Consultar
[mensagens privadas](PRIVATE_MESSAGES.md) antes de utilizar dados reais.

## O que faz cada parte

- **Frontend:** apresenta a página no navegador; usa Angular e TypeScript.
- **API:** recebe pedidos HTTP; usa C# e ASP.NET Core.
- **Domain:** receberá as entidades e as regras de negócio.
- **Infrastructure:** receberá a implementação do acesso a dados e a serviços.

Neste momento, os projetos Domain e Infrastructure não contêm classes.
O frontend e a API podem ser executados separadamente. A VM não é necessária
para estes dois testes iniciais, porque ainda não há consultas ao MySQL.

## Ferramentas

- Node.js 24.21.0 e npm 11.19.0 na preparação inicial.
- Angular 22.2.7 e Angular CLI local 22.2.8, registados no lockfile.
- SDK .NET 10.0.404. A versão de partida está registada no `global.json`.

O **runtime** permite executar uma aplicação .NET já compilada. O **SDK** inclui
as ferramentas necessárias para a criar e compilar. Ter o runtime instalado
não substitui a instalação do SDK.

Os ficheiros `package.json` e `package-lock.json` registam as dependências do
frontend. O `global.json` seleciona o SDK para este repositório e permite patches
compatíveis da mesma série. Não é necessário instalar um conector MySQL
nesta etapa para o modelo familiar. A funcionalidade privada
já inclui Entity Framework Core SQLite e ASP.NET Core Identity, restaurados pelo `dotnet build`.

Referências oficiais: [compatibilidade do Angular](https://angular.dev/reference/versions)
e [suporte do .NET](https://dotnet.microsoft.com/en-us/platform/support/policy).

## 1. Abrir a API

Num terminal PowerShell, a partir da pasta `AfterLife`:

```powershell
dotnet run --project .\backend\AfterLife.Api --launch-profile http
```

Deixar o terminal aberto e visitar <http://127.0.0.1:5080/health>.
O resultado esperado é:

```json
{"status":"ok","service":"AfterLife.Api"}
```

O endereço `/health` confirma apenas que a API responde. Não verifica a base
de dados. O endereço `/` não tem uma página e devolve 404 nesta etapa.

O ficheiro `Program.cs` cria a aplicação, regista o endpoint `/health` e inicia
o servidor. `launchSettings.json` define o endereço local e o ambiente de
desenvolvimento. Estes endereços HTTP destinam-se apenas aos testes locais.

## 2. Abrir o frontend

Noutro terminal PowerShell, a partir da pasta `AfterLife`:

```powershell
Set-Location .\frontend\afterlife-web
npm ci
npm start
```

Executar `npm ci` na primeira preparação, ou após uma alteração das dependências.
Se as dependências já estão instaladas, basta `npm start`.
Abrir <http://127.0.0.1:4200> e deixar este terminal aberto.

As alterações aos ficheiros do frontend atualizam a página durante o desenvolvimento.
Para verificar a comunicação entre as duas aplicações, abrir «Ligação ao servidor
local», no estado do projeto no fim da página, e clicar em «Verificar ligação».
O frontend pede `/api/health`; o proxy de desenvolvimento encaminha o pedido para
`http://127.0.0.1:5080/api/health`. Se a API estiver desligada, aparece uma mensagem
de indisponibilidade e a demonstração continua a funcionar. A verificação tem um
limite de cinco segundos e pode ser repetida.

O proxy está em `frontend/afterlife-web/proxy.conf.json`; alterações à sua configuração
exigem reiniciar `npm start`. Só funciona no servidor de desenvolvimento. Uma futura
publicação terá de encaminhar `/api` para a API na mesma origem; essa publicação
não está configurada nesta etapa. Não foi necessário abrir o acesso CORS.

Para parar qualquer um dos servidores, usar `Ctrl+C` no respetivo terminal.
Se a porta estiver ocupada, verificar primeiro se já existe um servidor deste projeto
em execução; não terminar processos de outros projetos.

## 3. Verificar a compilação

A partir da pasta `AfterLife`:

```powershell
dotnet build .\backend\AfterLife.slnx --configuration Release
Set-Location .\frontend\afterlife-web
npm run build
```

Compilar verifica se o código pode ser transformado numa aplicação executável.
Não substitui os futuros testes de autenticação, permissões e relações familiares.

## Verificação desta etapa — 28 de novembro de 2026

- Compilação .NET em Release concluída sem avisos ou erros.
- `GET /health` devolveu HTTP 200 e o JSON esperado; `GET /` devolveu 404.
- Compilação Angular de produção concluída sem avisos.
- Página inicial devolveu HTTP 200 e foi verificada no navegador a 1280 e 390 px.
- Links para as secções testados; sem erros ou avisos na consola do navegador.
- Ambos os servidores escutam apenas em `127.0.0.1`.

## Testes da demonstração e da API

Na pasta `frontend/afterlife-web`, executar `npm run test:demo` para verificar
os exemplos e a validação de respostas. Executar `npm run test:api` com a API
na porta 5080 e o Angular na porta 4200 ativos para verificar o endpoint de
memórias, o proxy e os endpoints de saúde. Usam o executor de testes do Node.js
24, sem dependências adicionais. Uma falha devolve um código de saída diferente
de zero. Estes testes não consultam nem alteram o MySQL.

## Pequeno exercício

1. Abrir `backend/AfterLife.Api/Program.cs` e identificar o endereço `/health`.
2. No navegador, confirmar os campos `status` e `service` da resposta.
3. Distinguir a porta `4200` do frontend da porta `5080` da API.

Continuar com o [modelo da base de dados](DATA_MODEL.md), o
[guia SQL 01 — famílias e pessoas](SQL_LESSON_01.md) e o
[guia SQL 02 — contas e membros](SQL_LESSON_02.md).

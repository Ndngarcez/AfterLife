# AfterLife Web

Esqueleto inicial do frontend Angular. A página apresenta o propósito do projeto;
ainda não existem contas, árvores genealógicas, gravação de memórias ou ligação à API.

## Executar no Windows

Nesta pasta, instalar as dependências fixadas no `package-lock.json`:

```powershell
npm ci
npm start
```

Abrir `http://127.0.0.1:4200`. O servidor de desenvolvimento fica acessível
apenas neste computador. Para parar, usar `Ctrl+C` no terminal.

## Verificar a compilação

```powershell
npm run build
```

O resultado fica em `dist/afterlife-web/browser/`, excluído do Git.

## Ficheiros principais

- `src/app/app.ts`: componente principal standalone.
- `src/app/app.html`: estrutura e conteúdo da página.
- `src/app/app.css`: apresentação da página e adaptação ao telemóvel.
- `src/app/app.routes.ts`: configuração de navegação, ainda sem vistas separadas.
- `src/styles.css`: estilos globais.
- `src/index.html`: idioma, título e metadados.

Foi utilizado o Angular CLI 22.2.0, com verificação estrita de tipos, CSS e routing.
O projeto não usa SSR, bibliotecas de interface, fontes externas ou analytics.
O Node.js 24.21.0 e o npm 11.19.0 foram usados na preparação inicial.

Nesta etapa, a compilação de produção verifica o TypeScript e os templates.
Os testes de comportamento serão introduzidos com as primeiras funcionalidades.

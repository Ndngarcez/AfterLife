# Mensagem privada local

Esta primeira implementação permite registar uma conta com nome de utilizador
e palavra-passe, entrar, guardar uma mensagem em texto e editá-la mais tarde.
Cada conta tem uma mensagem e uma história independentes. A pré-visualização não publica o texto.

«A Minha História», em <http://127.0.0.1:4200/minha-historia>, utiliza a mesma
conta para guardar um título e até 10 000 caracteres de narrativa pessoal.
Guardar a história não altera a última mensagem. É possível rever, editar e
exportar cada texto separadamente. Os rascunhos preparados com apoio de IA
devem indicar as fontes e ser revistos pelo autor; a aplicação não lê conversas
nem gera biografias automaticamente. Conteúdo pessoal nunca deve entrar no Git.

## Utilizar

Executar a API e o Angular conforme [GETTING_STARTED](GETTING_STARTED.md).
Abrir <http://127.0.0.1:4200/minha-mensagem>. Criar uma conta, escrever o título
e o texto e clicar em «Guardar mensagem privada». Só a confirmação do servidor
significa que a gravação terminou. Terminar sessão e voltar a entrar permite
reabrir a mensagem. Alterações por guardar originam um aviso ao sair.

«Descarregar cópia em texto» exporta a versão guardada aberta no editor para
`afterlife-minha-mensagem.txt`, em UTF-8. É necessário guardar alterações pendentes
antes de exportar. O ficheiro não tem cifragem nem palavra-passe; guardá-lo num
local privado. Esta cópia permite ler o texto fora da aplicação, mas não restaura
a conta, as chaves ou a base de dados. Não é feita qualquer partilha automática.
Se o navegador não suportar o download, «Copiar texto guardado» copia o título
e a mensagem para a área de transferência, mediante clique. A cópia também
é texto simples e pode ficar no histórico da área de transferência do sistema.

A palavra-passe exige 12 a 128 caracteres, incluindo maiúscula, minúscula e
número. Não existe ainda recuperação de acesso ou alteração de palavra-passe.
Guardar os dados de acesso num gestor de palavras-passe. As contas desta
funcionalidade são independentes de Windows, Ubuntu, MySQL e GitHub.

## Dados e proteção

- Base: `backend/AfterLife.Api/.local/private/afterlife.db`.
- Chaves de proteção: `backend/AfterLife.Api/.local/private/keys/`.
- `.local/` está excluído do Git. Não enviar a base nem as chaves ao GitHub.
- ASP.NET Core Identity guarda hashes das palavras-passe. A sessão usa cookie
  HttpOnly, SameSite Strict e duração de 30 minutos, renovada durante utilização.
- O título e o texto são protegidos com ASP.NET Core Data Protection, com
  finalidade distinta por utilizador. No Windows, as chaves são protegidas
  pelo DPAPI do utilizador Windows. Não é cifragem ponta a ponta: a API tem
  capacidade de decifrar o conteúdo. Nomes de utilizador e metadados não são cifrados.
- O acesso pelo computador e pela conta do sistema que executa a API continua
  a ser uma fronteira de confiança. Em Linux, os testes guardam as chaves na
  pasta temporária sem DPAPI; não usar essa configuração para alojamento real.
- A aplicação usa HTTP apenas em loopback. A API recusa o arranque fora de
  Development e os endpoints privados recusam endereços remotos e hosts não locais.
  Não colocar esta versão atrás de um proxy público nem abrir as portas na rede.
- Escritas exigem token antifalsificação associado à sessão. O autor é obtido
  das claims de autenticação, nunca de um ID submetido pelo cliente.
- Após cinco falhas de login, a conta fica bloqueada por 15 minutos. Os endpoints
  de registo/login têm também limite de 30 pedidos por minuto nesta instalação.
- As respostas privadas não são colocadas em cache. Os rascunhos por guardar
  ficam apenas em memória no separador, sem localStorage ou sessionStorage.
- Uma revisão identifica cada gravação; alterações simultâneas produzem 409,
  sem substituir silenciosamente a versão guardada.

Não existe ainda um sistema de cópias de segurança. Preservar a base e as chaves
em conjunto; perder as chaves pode tornar as mensagens irrecuperáveis. Uma cópia
das chaves DPAPI para outro computador/utilizador não constitui uma recuperação
testada. Antes de depender desta funcionalidade como arquivo, implementar e
testar cópias de segurança e recuperação.

## Testes

Depois de `dotnet build backend/AfterLife.slnx --configuration Release`, executar
`npm run test:private` em `frontend/afterlife-web`. O teste inicia uma API isolada
na porta 5081, usa `AFTERLIFE_DATA_DIR` para uma pasta temporária, cria apenas
contas fictícias e verifica acesso anónimo, CSRF, validação, isolamento entre
contas, conflito de gravações, logout, bloqueio e persistência após reinício.
A base pessoal não é utilizada. O teste termina o processo que iniciou e remove
a sua pasta temporária. Esta verificação também corre no GitHub Actions.

O esquema SQLite inicial é criado com `EnsureCreated`. A tabela `LifeStories`
é acrescentada de forma idempotente às instalações existentes, sem alterar
contas ou mensagens. O teste verifica esta atualização, a separação da história,
permissões, validação, revisões e persistência cifrada após reinício.
Outras alterações futuras exigem migrações que preservem os dados; não apagar
a base para aplicar alterações.

## Ainda por implementar

Recuperação de conta, migrações versionadas, cópias de segurança, áudio/vídeo,
pessoas de confiança, confirmação de falecimento, autorização e revogação de
partilha, agendamento e reprodução sincronizada. A contagem da demonstração
continua fictícia e nunca dá acesso às mensagens privadas.

Referências: [ASP.NET Core Identity](https://learn.microsoft.com/aspnet/core/security/authentication/identity-configuration)
e [Data Protection](https://learn.microsoft.com/aspnet/core/security/data-protection/introduction).

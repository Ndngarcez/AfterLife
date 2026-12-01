# Primeiro modelo da base de dados AfterLife

**Estado:** desenho inicial de 29 de novembro de 2026, atualizado em 1 de dezembro.
As tabelas `families` e `people` foram implementadas na
[primeira etapa SQL](SQL_LESSON_01.md). A [segunda etapa](SQL_LESSON_02.md)
acrescenta `users` e `family_memberships`. As restantes cinco tabelas, a
autenticação, a autorização na API e as regras transacionais continuam propostas.
Os exemplos deste modelo são fictícios.

Para a primeira leitura, começar pelas secções 1 e 2. O dicionário de campos e
as regras seguintes ficam como referência para os futuros exercícios SQL.

## 1. Começar por quatro ideias

| Conceito | O que representa | Exemplo fictício |
| --- | --- | --- |
| Conta (`users`) | Alguém que pode entrar na aplicação | Ana Exemplo, com um endereço de acesso |
| Família (`families`) | Um espaço privado com uma árvore e as suas memórias | Família Exemplo |
| Pessoa (`people`) | Alguém representado na árvore, com ou sem conta | Manuel Exemplo, antepassado de Ana |
| Memória (`memories`) | Um relato ou registo associado à família | Uma recordação de uma festa |

Uma conta pode colaborar em várias famílias. Uma pessoa falecida pode ter um
perfil sem nunca ter tido uma conta. Não ligamos automaticamente uma conta a
uma pessoa por terem o mesmo nome ou endereço de email.

Nesta primeira versão do modelo, cada família corresponde a uma árvore e cada
perfil pertence a uma família. Representar a mesma pessoa noutra família cria
outro perfil, mediante uma ação explícita; não partilha automaticamente dados
nem permissões. A união de árvores exigirá um desenho próprio mais tarde.

## 2. Diagrama das nove tabelas

```mermaid
erDiagram
    users ||--o{ family_memberships : participa
    families ||--|{ family_memberships : tem_membros
    families ||--o{ people : contem
    families ||--o{ memories : guarda
    users ||--o{ memories : regista
    people ||--o{ parent_child_relationships : como_progenitor
    people ||--o{ parent_child_relationships : como_filho
    memories ||--o{ memory_people : menciona
    people ||--o{ memory_people : aparece_em
    memories ||--o{ memory_sources : identifica_fontes
    memories ||--o{ memory_attachments : tem_anexos
    memory_attachments |o--o{ memory_sources : pode_sustentar
```

Ler `||` como «exatamente um», `o{` como «zero ou vários», `|{` como «um ou vários»
e `|o` como «zero ou um». Por exemplo, uma conta pode registar várias memórias,
mas cada memória tem uma conta responsável pelo seu registo.

Uma família válida terá pelo menos um membro ativo com o papel `owner`.
A linha do diagrama exprime essa intenção; uma chave estrangeira, por si só,
não obriga uma família a ter membros. A criação da família e do primeiro
proprietário terá de acontecer na mesma transação.

## 3. O papel de cada tabela

Os campos abaixo descrevem o modelo. As quatro tabelas já criadas têm os tipos
e limites definidos nos scripts 001 e 003; as restantes são propostas a confirmar
quando escrevermos cada `CREATE TABLE`.

### `users` — contas de acesso

- `id`: identificador da conta, chave primária.
- `display_name`: nome apresentado na aplicação.
- `email` e `normalized_email`: endereço original e coluna gerada com
  `LOWER(TRIM(email))`, calculada pelo MySQL e com índice único.
- `password_hash`: resultado do futuro mecanismo de hashing da autenticação;
  `NULL` significa que não existe credencial configurada.
- `created_at` e `deactivated_at`: criação e eventual desativação da conta.

`normalized_email` é único com comparação `utf8mb4_0900_bin`. A política inicial
ignora maiúsculas e espaços comuns exteriores, mas preserva pontos, `+` e acentos.
Não valida a sintaxe nem a posse do email, nem normaliza NFC/IDNA. O guia SQL 02
explica os limites e a necessidade de adaptar o normalizador/mapeamento do Identity.
As palavras-passe nunca serão guardadas em texto simples nem calculadas com uma
função SQL. A integração de autenticação deverá usar componentes mantidos do
ASP.NET Core. Esta entidade ainda não é um esquema completo de ASP.NET Core
Identity: tokens, confirmação de email, bloqueio e recuperação de acesso serão
desenhados antes de implementar o login. Consultar a
[configuração oficial do Identity](https://learn.microsoft.com/en-us/aspnet/core/security/authentication/identity-configuration).

### `families` — espaços familiares

- `id`: chave primária.
- `name`: nome escolhido para a família; não precisa de ser globalmente único.
- `description`: apresentação opcional.
- `created_at`: momento da criação.

Os dados são privados por defeito. Nesta iteração não existe uma opção de
publicação da árvore ou das memórias.

### `family_memberships` — acesso às famílias

- `family_id` e `user_id`: identificam a família e a conta.
- `role`: `owner`, `editor` ou `viewer`.
- `joined_at` e `revoked_at`: início e eventual revogação do acesso.
- Chave primária composta: `(family_id, user_id)`; uma associação por par.

A tabela e os valores permitidos já existem; o papel por defeito é `viewer`.
O exercício SQL 02 demonstra a filtragem de participações ativas. O comportamento
de acesso da tabela seguinte ainda terá de ser aplicado pela API.

| Papel ativo | Consultar | Criar e editar conteúdo | Gerir membros e papéis |
| --- | --- | --- | --- |
| `viewer` | Sim | Não | Não |
| `editor` | Sim | Sim | Não |
| `owner` | Sim | Sim | Sim |

Uma conta desativada ou uma associação com `revoked_at` preenchido não concede
acesso. A API verificará estas condições em cada pedido, incluindo downloads.
Não será permitido revogar, desativar ou despromover o último proprietário
ativo de uma família. A regra terá de considerar também pedidos concorrentes.

Nesta primeira iteração, todos os membros ativos podem ler o conteúdo da sua
família. Memórias visíveis apenas para uma pessoa ou para parte dos membros
necessitarão de uma extensão explícita do modelo de permissões.

### `people` — perfis na árvore

- `id`: chave primária; `family_id`: família a que pertence o perfil.
- `full_name`: nome completo, sem exigir que seja único.
- `birth_date`, `death_date`: datas completas, opcionais.
- `birth_date_note`, `death_date_note`: informação parcial ou aproximada, opcional.
- `life_status`: `living`, `deceased` ou `unknown`; por defeito, `unknown`.
- `birth_place`, `occupation`, `biography`: informação opcional.
- `created_at` e `updated_at`: momentos de criação e última alteração.

Uma data desconhecida fica `NULL`. Se só soubermos «cerca de 1940», registamos
essa indicação na nota e deixamos a data completa vazia; não inventamos
`1940-01-01`. `death_date = NULL` não significa que a pessoa está viva.
Se houver uma data ou nota de falecimento, o estado deverá ser `deceased`.
Notas opcionais vazias devem ser normalizadas para `NULL` pela futura API.

Quando ambas as datas completas forem conhecidas, a data de falecimento não
pode ser anterior à de nascimento. As notas de datas parciais não permitem
comparações cronológicas fiáveis nesta fase. A pesquisa estruturada por ano
aproximado e a evidência por campo serão extensões posteriores.

### `parent_child_relationships` — pais e filhos

- `family_id`, `parent_person_id`, `child_person_id`: identificam uma ligação dirigida.
- `relationship_type`: `biological`, `adoptive` ou `unspecified`.
- Chave primária composta: `(family_id, parent_person_id, child_person_id)`.

Uma linha significa «esta pessoa é progenitor desta outra pessoa». Não significa
que sejam um casal. Um par terá um tipo nesta primeira iteração, que poderá ser
corrigido quando se obtiver mais informação.

Não colocamos uma lista de filhos numa coluna nem criamos colunas `child_1`,
`child_2`, etc. Cada nova ligação é uma linha. Também não fixamos um limite geral
de dois progenitores, nem inferimos o género a partir da posição na árvore.

Irmãos, avós e outros graus de ascendência serão obtidos percorrendo estas
ligações. Ao apresentar irmãos, será necessário explicitar os tipos de filiação
considerados; partilhar um progenitor adotivo não prova parentesco biológico.
Casais, divórcios e tutelas terão um modelo próprio numa iteração seguinte do MVP.

### `memories` — relatos e registos

- `id`: chave primária; `family_id`: família que guarda a memória.
- `created_by_user_id`: conta que introduziu o registo.
- `title`, `body`: título e conteúdo.
- `event_date`, `event_date_note`: data completa ou indicação parcial, opcionais.
- `record_type`: `recollection`, `documented` ou `mixed`.
- `original_author_note`: identificação ou atribuição do narrador/autor original, se conhecida.
- `created_at` e `updated_at`: criação e última alteração do registo.

Quem introduz um diário antigo pode ser diferente de quem o escreveu. A interface
deverá distinguir «registado por» da autoria ou narração original.
`created_by_user_id` referencia `users`, não a associação ativa à família;
revogar o acesso não apaga a autoria dos registos anteriores.

| Tipo | Significado |
| --- | --- |
| `recollection` | Recordação pessoal; pode incluir fontes auxiliares. |
| `documented` | Relato acompanhado por pelo menos uma fonte identificada. |
| `mixed` | Combina recordação e informação apoiada em fontes; também exige uma fonte. |

**Ter uma fonte não comprova automaticamente a verdade do relato.** Num registo
misto, o texto deverá identificar o que é recordação e o que vem de cada fonte.
Esta classificação aplica-se à memória inteira; ainda não associa cada frase ou
campo a uma prova. Esse detalhe terá de ser resolvido antes de uma futura IA
apresentar afirmações como factos ou interpretações.

### `memory_people` — pessoas mencionadas numa memória

- `family_id`, `memory_id`, `person_id`: chave primária composta.
- Liga uma memória a uma pessoa da mesma família, sem duplicar o texto.

Uma memória pode mencionar várias pessoas, e uma pessoa pode aparecer em várias
memórias: é uma relação muitos-para-muitos. Uma memória ainda sem pessoas
associadas continua a pertencer à família, como uma história sobre a casa familiar.

### `memory_attachments` — ficheiros das memórias

- `id`: chave primária; `family_id` e `memory_id`: memória a que pertence o ficheiro.
- `original_name`: nome de apresentação do ficheiro.
- `storage_key`: identificador interno e único do ficheiro no armazenamento.
- `media_type`, `byte_size`, `sha256`: tipo validado, tamanho e resumo de integridade.
- `created_at`: momento em que o ficheiro foi associado.

Fotografias, vídeos, documentos e gravações ficam em armazenamento privado;
a tabela guarda os metadados, não um endereço público. A API terá de autorizar
o acesso antes de entregar o ficheiro. Os backups e exportações terão de incluir
tanto os registos MySQL como os ficheiros correspondentes.

Nesta iteração, cada anexo pertence a uma única memória. As fotografias de uma
pessoa podem ser obtidas pelas memórias que a mencionam; uma fotografia de perfil
escolhida e a reutilização do mesmo anexo serão decisões posteriores.

### `memory_sources` — referências que acompanham uma memória

- `id`: chave primária; `family_id` e `memory_id`: memória a que pertence a referência.
- `citation`: descrição obrigatória que permita identificar a fonte.
- `source_url`: ligação externa opcional, por exemplo para um arquivo público.
- `attachment_id`: anexo opcional que contém o documento referido.
- `created_at`: momento do registo da referência.

Uma fonte pode ser uma referência bibliográfica sem ficheiro carregado.
Se indicar um anexo, esse anexo tem de pertencer à mesma memória e família.
Um anexo não é automaticamente uma fonte, e uma ligação externa pode deixar de
funcionar; a descrição da referência não deve depender apenas desse endereço.

## 4. Chaves e tipos de dados, passo a passo

Uma **chave primária (PK)** identifica uma linha. Uma **chave estrangeira (FK)**
exige que a linha referenciada exista. Uma chave **composta** usa várias colunas.
Uma restrição **UNIQUE** impede repetições e um **CHECK** valida condições de uma linha.

Proposta para os primeiros scripts:

| Utilização | Tipo a estudar | Razão |
| --- | --- | --- |
| IDs independentes | `BIGINT` positivo com `AUTO_INCREMENT` | Identificador estável, compatível com `long` em C#. |
| FKs desses IDs | O mesmo `BIGINT`, com o mesmo sinal | Compatibilidade entre chaves. |
| Nome | `VARCHAR(200)` | Texto de comprimento limitado; nomes repetidos são permitidos. |
| Título | `VARCHAR(250)` | Limite explícito para apresentação e validação. |
| Biografia ou relato | `TEXT` | Texto mais longo. |
| Data completa de um evento | `DATE`, permitindo `NULL` | Não tem hora nem fuso horário. |
| Criação/alteração | `DATETIME(6)` | Guardar em UTC com a ligação/aplicação configurada para isso. |
| Papel, tipo ou estado | `VARCHAR` com `CHECK` dos valores permitidos | Catálogo pequeno e regras visíveis no SQL. |

As tabelas usarão InnoDB e texto `utf8mb4`. Tipos, sinal e ordem das colunas nas
FKs e nos índices terão de corresponder. Consultar as
[regras de chaves estrangeiras do MySQL 8](https://dev.mysql.com/doc/refman/8.0/en/create-table-foreign-keys.html).

### Impedir ligações entre famílias diferentes

Verificar apenas que `person_id` existe não basta. Para impedir que uma memória
da família A seja ligada a uma pessoa da família B, prevemos:

| Na tabela | Regra prevista |
| --- | --- |
| `people` | `UNIQUE (family_id, id)` |
| `memories` | `UNIQUE (family_id, id)` |
| `memory_attachments` | `UNIQUE (family_id, memory_id, id)` e `UNIQUE (storage_key)` |
| `parent_child_relationships` | Duas FKs compostas `(family_id, parent_person_id)` e `(family_id, child_person_id)` para `people (family_id, id)` |
| `memory_people` | FK `(family_id, memory_id)` para `memories`; FK `(family_id, person_id)` para `people` |
| `memory_sources` e `memory_attachments` | FK `(family_id, memory_id)` para `memories (family_id, id)` |
| `memory_sources` | FK opcional `(family_id, memory_id, attachment_id)` para `memory_attachments (family_id, memory_id, id)` |

Todos os `family_id` e os IDs obrigatórios serão `NOT NULL`. Só o `attachment_id`
da fonte é opcional nessa FK. Estas restrições preservam o isolamento dos
registos; a API continua responsável por autorizar quem os consulta ou altera.

Começaremos pelos índices das PKs, FKs e unicidade. Um índice inverso em
`family_memberships (user_id, family_id)` facilita encontrar as famílias de uma
conta; um índice em `memory_people (family_id, person_id, memory_id)` facilita
encontrar as memórias de uma pessoa. Outros índices dependerão das consultas reais.

## 5. Regras que precisam da aplicação e de transações

O MySQL não permite subconsultas num `CHECK`. Assim, verificar uma linha não é
suficiente para detetar um ciclo na árvore ou exigir uma fonte noutra tabela.
Ver as [limitações oficiais de CHECK](https://dev.mysql.com/doc/refman/8.0/en/create-table-check-constraints.html).

| Regra | Onde será garantida |
| --- | --- |
| Um perfil não pode ser progenitor de si próprio | `CHECK (parent_person_id <> child_person_id)` |
| Não repetir o mesmo par de progenitor e filho | PK composta |
| Não ligar registos de famílias diferentes | FKs compostas |
| Não fechar um ciclo, como A → B → C → A | Validação do grafo dentro de uma transação |
| Manter pelo menos um proprietário ativo | Regra transacional ao alterar membros ou desativar contas |
| `documented`/`mixed` exige pelo menos uma fonte | Validação transacional ao guardar a memória e ao remover fontes |
| Só membros autorizados podem consultar/alterar | Autorização na API, incluindo anexos |

Para acrescentar uma ligação A → B, será necessário procurar um caminho já
existente de B até A. Essa procura inclui todos os tipos de filiação modelados.
Uma FK não deteta esse ciclo.

Para evitar que dois pedidos validem simultaneamente ligações incompatíveis,
as alterações da árvore deverão adquirir um bloqueio na linha da família
(`SELECT ... FOR UPDATE`), consultar o estado atual e gravar na mesma transação.
A implementação terá de usar uma leitura atual após o bloqueio, por exemplo
com `READ COMMITTED`; não pode validar sobre um snapshot anterior. Todos os
caminhos de escrita, incluindo importações e futuras ferramentas administrativas,
terão de cumprir o mesmo protocolo. Esta regra será testada com pedidos concorrentes.
É uma proposta de implementação apoiada nas regras de
[leituras com bloqueio](https://dev.mysql.com/doc/refman/8.0/en/innodb-locking-reads.html)
e [isolamento das transações](https://dev.mysql.com/doc/refman/8.0/en/innodb-transaction-isolation-levels.html)
do MySQL; ainda não foi implementada nem testada no AfterLife.

Alterações de proprietários e de fontes também precisam de proteger a respetiva
regra durante a transação. Na desativação de uma conta que participa em várias
famílias, será necessário verificar todas as famílias afetadas e adquirir os
bloqueios numa ordem estável.

Na primeira implementação, preferimos `ON DELETE RESTRICT` nos registos de
famílias, pessoas, contas, memórias, fontes e anexos. A remoção definitiva será
um fluxo explícito, em vez de apagar o arquivo inteiro por cascata. Revogar um
membro remove acesso, não conteúdo. Esta decisão não substitui o futuro desenho
de eliminação ou anonimização de uma conta.

## 6. Exemplo e casos a testar mais tarde

Tudo nesta secção é fictício e ainda não foi inserido na base de dados.

- A conta Ana Exemplo é `owner` da Família Exemplo, com `family_id = 10`.
- Os perfis Manuel Exemplo (`101`) e Clara Exemplo (`102`) pertencem à família `10`.
- Uma ligação indica `101 → 102`: Manuel é progenitor de Clara.
- A memória `501` pertence à família `10` e foi registada por Ana.
- Duas linhas de `memory_people` ligam `(10, 501, 101)` e `(10, 501, 102)`.

O texto da memória é guardado uma única vez. As duas linhas de ligação permitem
encontrá-lo no perfil de Manuel e no de Clara: este é um exemplo de normalização.

| Tentativa | Resultado esperado quando as regras estiverem implementadas |
| --- | --- |
| Criar outra pessoa chamada Manuel Exemplo | Aceitar; nomes não identificam unicamente uma pessoa. |
| Associar a memória `501` a uma pessoa da família `20` | Rejeitar pela FK composta. |
| Inserir a ligação `101 → 101` | Rejeitar pelo `CHECK`. |
| Inserir `102 → 101` depois de existir `101 → 102` | Rejeitar por criar um ciclo. |
| Repetir `(10, 501, 101)` | Rejeitar pela PK composta. |
| Guardar uma pessoa sem data de nascimento | Aceitar com `NULL`. |
| Remover a última fonte de uma memória `documented` | Rejeitar, ou alterar explicitamente a classificação na mesma transação. |
| Referir numa fonte um anexo de outra memória | Rejeitar pela FK composta. |
| Revogar o único `owner` ativo | Rejeitar até existir outro proprietário ativo. |
| Um antigo membro tentar descarregar um anexo | Negar acesso, mantendo a autoria histórica. |

## 7. Ordem das próximas tarefas

1. Rever este modelo e compreender `users` versus `people`, PK, FK e muitos-para-muitos.
2. Escrever o primeiro exercício SQL com `families` e `people`, para estudar a
   relação um-para-muitos, usando apenas dados fictícios de desenvolvimento.
3. Desenvolver contas e membros; antes de qualquer funcionalidade na API, aplicar
   a regra do proprietário ativo e a autorização. O exercício anterior, isolado,
   não representa ainda um espaço familiar pronto para utilização.
4. Acrescentar filiação e testar relações inválidas e ciclos.
5. Acrescentar memórias, associações, anexos e fontes, com as validações descritas.

Cada passo terá o seu SQL manual e a sua verificação. As estruturas SQL de
`families`, `people`, `users` e `family_memberships` estão criadas; consultar
os guias SQL 01 e 02. O próximo passo continua a ser a regra do proprietário
ativo e a autorização, antes de expor funcionalidades na API.
Este desenho também não é um modelo
completo de autenticação, proveniência por facto ou preservação a longo prazo;
essas decisões serão detalhadas antes de implementar as respetivas funcionalidades.

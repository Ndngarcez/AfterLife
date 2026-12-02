# SQL 02 — Contas e membros das famílias

**Concluído no MySQL 8.0.46 em 1 de dezembro de 2026.** As duas tabelas foram criadas e os 35 testes passaram, mantendo as quatro tabelas sem registos.
Esta etapa acrescenta a estrutura das contas e das associações às famílias.
Ainda não implementa registo, login ou autorização na API.

## A relação muitos-para-muitos

```mermaid
erDiagram
    users ||--o{ family_memberships : participa
    families ||--o{ family_memberships : recebe
    users {
        bigint id PK
        varchar display_name
        varchar email
        varchar normalized_email UK
    }
    family_memberships {
        bigint family_id PK, FK
        bigint user_id PK, FK
        varchar role
    }
    families {
        bigint id PK
        varchar name
    }
```

Uma conta pode participar em várias famílias e uma família pode ter várias
contas. Guardamos cada participação numa linha de `family_memberships`.
Não colocamos uma lista de famílias dentro de `users`.

A chave primária `(family_id, user_id)` impede repetir o mesmo par. As duas
chaves estrangeiras exigem que a família e a conta existam. O índice
`(user_id, family_id)` permite começar a pesquisa pela conta.

`users` representa quem poderá entrar na aplicação. `people` continua a
representar as pessoas da árvore, incluindo antepassados sem conta. Não há
associação automática entre estas tabelas pelo nome.

## Ficheiros e ordem de execução

| Ficheiro | Finalidade |
| --- | --- |
| [003_create_users_memberships.sql](../database/scripts/003_create_users_memberships.sql) | Criar as duas tabelas, uma vez, depois do script 001. |
| [004_practice_users_memberships.sql](../database/scripts/004_practice_users_memberships.sql) | Praticar INSERT, JOIN, UPDATE e ROLLBACK com dados fictícios. |
| [Test-UsersMemberships.ps1](../database/tests/Test-UsersMemberships.ps1) | Verificar as restrições e a filtragem de membros no MySQL. |

O script 003 não apaga tabelas nem usa `IF NOT EXISTS`. Se alguma tabela já
existir, parar e inspecionar o esquema. `CREATE TABLE` faz commit implícito:
as duas criações não formam uma única transação e podem ficar parcialmente
concluídas se existir um erro. Não executar DDL durante o exercício 004.

## Email original e email normalizado

`email` conserva o texto introduzido. `normalized_email` é uma coluna gerada:
o próprio MySQL calcula `LOWER(TRIM(email))` ao inserir ou alterar o email.
Não se fornece esta coluna nos INSERTs ou UPDATEs.

Por exemplo, `  Ana@EXAMPLE.INVALID  ` produz `ana@example.invalid`.
O índice `UNIQUE` impede outra conta com esse mesmo valor normalizado,
mesmo que a primeira conta esteja desativada.

Esta é uma política explícita do AfterLife: ignora maiúsculas e espaços comuns
nas extremidades; preserva pontos, o sinal `+` e acentos. A comparação usa
`utf8mb4_0900_bin`, sem eliminar diferenças de acentos ou de espaços finais.
Não tentamos adivinhar se dois endereços diferentes chegam à mesma caixa de correio.

Esta transformação não valida a sintaxe nem confirma a posse do email. Também
não normaliza Unicode NFC, nomes de domínio IDNA, tabs ou quebras de linha.
A futura autenticação terá de definir estas validações e adaptar o mapeamento
e o normalizador do ASP.NET Core Identity; este esquema não é o modelo completo
do Identity. A escolha de uma coluna gerada evita depender de todos os futuros
caminhos de escrita calcularem o campo da mesma forma.

## Credenciais e papéis

`password_hash` fica `NULL` quando não há credencial configurada, como em todos
os exemplos desta etapa. Isso não permite entrar na aplicação. Nunca preencher
o campo com uma palavra-passe em texto simples ou com um hash feito em SQL.
O CHECK rejeita texto vazio, mas não consegue comprovar que um valor seja um
hash seguro. Essa responsabilidade será do componente de autenticação.

| Papel | Comportamento previsto para a API |
| --- | --- |
| `viewer` | Consultar o conteúdo da família. É o valor por defeito. |
| `editor` | Consultar, criar e editar conteúdo. |
| `owner` | Gerir também os membros e os seus papéis. |

Os valores são exatos: `OWNER` e `owner ` são rejeitados. Não existe um papel
global na conta; a mesma pessoa pode ser `owner` numa família e `viewer` noutra.

## Revogar uma participação ou desativar uma conta

- `family_memberships.revoked_at` retira a participação numa família.
- `users.deactivated_at` desativa a conta, afetando todas as suas participações.
- A data de revogação não pode anteceder `joined_at`; a de desativação não pode
  anteceder `created_at`. Estas datas são guardadas em UTC.

A consulta do exercício aplica os dois filtros:

```sql
SELECT u.display_name, fm.role
FROM family_memberships AS fm
INNER JOIN users AS u ON u.id = fm.user_id
WHERE fm.family_id = @membership_practice_family_a
  AND fm.revoked_at IS NULL
  AND u.deactivated_at IS NULL;
```

Os filtros demonstram como encontrar participações ativas. Não restringem,
por si só, o acesso de uma aplicação: ainda não há endpoints que os apliquem.
As chaves estrangeiras também não verificam quem está a fazer o pedido.

A regra de manter pelo menos um proprietário ativo por família ainda falta.
Terá de ser aplicada em transações, incluindo alterações concorrentes e
desativação de contas que pertençam a várias famílias. Não é garantida por
um CHECK ou por uma chave estrangeira. A autorização e essa regra serão a
etapa seguinte, antes de permitir usar estas tabelas através da API.

## Experimentar no Workbench

1. Abrir a ligação de desenvolvimento com a VM ligada.
2. Abrir o script 004 e executar o ficheiro completo na mesma ligação.
3. Observar Ana como `owner` da família A e `viewer` da B; Rui como `editor`
   da A; Clara como `owner` da B. O primeiro JOIN mostra quatro associações.
4. Após revogar a participação de Rui, o filtro ativo mostra três associações.
5. Após reativar essa participação e desativar a conta Rui, continuam três.
6. Confirmar as três contagens a zero depois do `ROLLBACK`.

O exercício preserva um proprietário ativo em cada família. Usa emails
fictícios com um prefixo único, não cria credenciais e não guarda os exemplos.
Se ocorrer um erro a meio, executar `ROLLBACK;` nessa mesma ligação antes de
repetir. Os números AUTO_INCREMENT consumidos não são recuperados.

## Pequeno exercício para ti

No script 004, muda apenas o papel de Rui de `editor` para `viewer`. Executa
novamente o ficheiro completo e observa a coluna `role` do primeiro JOIN.
O número de associações deverá continuar igual. Mantém o `ROLLBACK` no fim.

## Referências

- [Colunas geradas e índices no MySQL 8](https://dev.mysql.com/doc/refman/8.0/en/create-table-generated-columns.html).
- [Restrições CHECK e tratamento de NULL](https://dev.mysql.com/doc/refman/8.0/en/create-table-check-constraints.html).
- [Comparações binárias e espaços finais](https://dev.mysql.com/doc/refman/8.0/en/charset-binary-collations.html).
- [Execução e resultados dos testes](../database/tests/README.md).

Continuar com o [exercício SQL 03](SQL_LESSON_03.md), sobre o último proprietário.

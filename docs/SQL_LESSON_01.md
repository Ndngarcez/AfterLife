# SQL 01 — Famílias e pessoas

**Concluído no MySQL do Ubuntu em 30 de novembro de 2026.**
As tabelas `families` e `people` estão criadas em `afterlife_dev`.
Os testes terminaram com zero registos em ambas as tabelas.

## A relação que construímos

```mermaid
erDiagram
    families ||--o{ people : contem
    families {
        bigint id PK
        varchar name
    }
    people {
        bigint id PK
        bigint family_id FK
        varchar full_name
    }
```

Uma família pode conter várias pessoas. Cada pessoa pertence a uma família.

- `families.id` é a chave primária que identifica a família.
- `people.id` identifica a pessoa.
- `people.family_id` é uma chave estrangeira: tem de corresponder a um `families.id` existente.

O nome pode repetir-se. Os IDs identificam as linhas mesmo quando duas pessoas
têm o mesmo nome. `AUTO_INCREMENT` permite ao MySQL atribuir esses IDs.

## Os ficheiros desta etapa

| Ficheiro | Função | Como usar agora |
| --- | --- | --- |
| [001_create_families_people.sql](../database/scripts/001_create_families_people.sql) | Cria as duas tabelas e as suas restrições. | Já aplicado neste Ubuntu. Abrir para estudar; não voltar a executar nesta base. |
| [002_practice_families_people.sql](../database/scripts/002_practice_families_people.sql) | Insere exemplos, faz um `JOIN` e anula os dados no fim. | Pode ser repetido, executando o ficheiro completo na mesma ligação. |
| [Test-FamiliesPeople.ps1](../database/tests/Test-FamiliesPeople.ps1) | Executa 24 testes de integridade. | Ver o [guia técnico dos testes](../database/tests/README.md). |

O script 001 não usa `DROP TABLE` nem esconde tabelas existentes com
`IF NOT EXISTS`. Se já existir uma tabela com o mesmo nome, o erro obriga-nos
a verificar o seu esquema. Não se deve apagar uma tabela para ultrapassar esse erro.
`CREATE TABLE` faz commit implícito: se a segunda criação falhar, a primeira
pode já ter ficado concluída. Não executar DDL no meio do exercício transacional.

## Experimentar no MySQL Workbench

1. Ligar a VM `AfterLife-Dev` e abrir a ligação `AfterLife - Ubuntu via SSH`.
2. Atualizar a lista **Schemas**, expandir `afterlife_dev` e depois **Tables**.
3. Abrir o ficheiro `002_practice_families_people.sql` através de **File → Open SQL Script**.
4. Executar o ficheiro completo com **Query → Execute (All or Selection)**, sem texto selecionado.
5. Observar os resultados: duas pessoas no `JOIN`, contagem `2` e, após o `ROLLBACK`, contagens `0` e `0`.

Também podes confirmar a estrutura com comandos só de leitura:

```sql
USE afterlife_dev;
SHOW TABLES;
DESCRIBE families;
DESCRIBE people;
SHOW CREATE TABLE people;
```

## Entender os comandos do exercício

`INSERT INTO` cria linhas. `LAST_INSERT_ID()` devolve o ID gerado pela última
inserção nesta ligação; o exemplo guarda-o em `@practice_family_id`.

O `JOIN` relaciona as pessoas com a respetiva família:

```sql
FROM families AS f
INNER JOIN people AS p ON p.family_id = f.id
```

`f` e `p` são nomes curtos, chamados aliases. A condição `p.family_id = f.id`
indica como encontrar a família de cada pessoa. O `WHERE` do exercício limita
os resultados à família fictícia que acabámos de criar.

`START TRANSACTION` inicia a transação. `ROLLBACK` desfaz as inserções ainda não
confirmadas. Não trocar por `COMMIT` neste exercício: o objetivo é praticar sem
guardar os exemplos. Se acontecer um erro a meio no Workbench, executar
`ROLLBACK;` nessa mesma ligação antes de repetir o ficheiro completo.

Os números `AUTO_INCREMENT` consumidos não são recuperados pelo `ROLLBACK`.
Por isso, podem existir intervalos entre IDs; isso não significa que se perderam
registos. Nunca assumir que o primeiro ID disponível será `1`.

## O que a base já rejeita

- Uma pessoa cuja família não exista.
- Apagar uma família que ainda tenha pessoas associadas.
- Nomes vazios ou compostos apenas por espaços comuns.
- Estados diferentes de `living`, `deceased` e `unknown`, incluindo maiúsculas ou espaços finais.
- Uma data de falecimento anterior à data completa de nascimento.
- Uma data ou nota de falecimento sem o estado `deceased`.
- Datas impossíveis ou com valores zero, nas sessões configuradas pelos scripts.
- IDs repetidos.

As datas podem ser `NULL` quando não são conhecidas. Uma data aproximada fica
na nota: não inventamos o primeiro dia do ano. Uma pessoa sem data de
falecimento não é automaticamente considerada viva; o estado por defeito é `unknown`.

Os scripts configuram apenas a sua sessão em UTC e em modo SQL estrito.
As futuras ligações de escrita da API também terão de aplicar estas opções.
`created_at` é preenchido automaticamente e `people.updated_at` é atualizado
quando o conteúdo da linha muda. Os campos usam `DATETIME(6)`.

Há limites intencionais nesta etapa: `TRIM` rejeita espaços comuns, não todas
as formas de whitespace. A futura API deverá normalizar tabs, quebras de linha
e campos opcionais vazios. Uma nota de falecimento vazia deve ser convertida
para `NULL`; qualquer valor não nulo exige `deceased` na restrição atual.
Não existem ainda contas, permissões, relações entre pais e filhos ou acesso
a estas tabelas pela API. Estas tabelas de aprendizagem, isoladas, não são uma
funcionalidade pronta para guardar dados pessoais reais.

## Verificações realizadas

- MySQL `8.0.46`, motor InnoDB e texto `utf8mb4`.
- `SHOW CREATE TABLE` confirmou PKs, FK, chave única composta e cinco `CHECKs`.
- **24 testes passaram**, cobrindo casos válidos, inválidos, Unicode, datas,
  valores por defeito, atualização automática e integridade referencial.
- Exercício repetível executado: duas linhas no `JOIN`, seguido de `ROLLBACK`.
- Contagens finais: **0 famílias e 0 pessoas**.

As regras técnicas seguem a documentação de
[chaves estrangeiras](https://dev.mysql.com/doc/refman/8.0/en/create-table-foreign-keys.html),
[CHECK](https://dev.mysql.com/doc/refman/8.0/en/create-table-check-constraints.html) e
[datas automáticas](https://dev.mysql.com/doc/refman/8.0/en/timestamp-initialization.html)
do MySQL 8. Os resultados acima foram verificados nesta base de desenvolvimento.

## Pequeno exercício para ti

No script 002, acrescenta um terceiro `INSERT INTO people` antes do `SELECT`,
com um nome fictício e `@practice_family_id`. Mantém o `ROLLBACK` no fim.
O `JOIN` deverá mostrar três pessoas e a primeira contagem deverá ser `3`;
as duas contagens finais deverão continuar a ser `0`.

Depois de compreendermos esta relação, continuar com o
[guia SQL 02 — contas e membros](SQL_LESSON_02.md). Essa etapa acrescenta a
estrutura das participações; a autorização na API será desenvolvida depois.

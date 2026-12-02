# SQL 04 — Papéis e contas com várias famílias

**Validado no MySQL em 2 de dezembro de 2026:** os sete resultados devolveram
`1`, incluindo a confirmação da remoção dos dados fictícios por ROLLBACK.

O [script 006](../database/scripts/006_practice_owner_account_changes.sql)
acrescenta um exercício com Ana e Rui, duas contas fictícias, e duas famílias.
Requer os scripts de criação 001, 003 e 007. Executar completo no Workbench, numa
ligação sem transação pendente. Os sete resultados devem devolver `1`.

Ana começa como proprietária das duas famílias. Rui é proprietário apenas da
primeira. Desativar Ana deixaria a segunda família sem proprietário ativo,
por isso a alteração é impedida. Tornar Rui editor da segunda família também
não resolve: um editor não tem as responsabilidades de um proprietário.

Depois de tornar Rui proprietário das duas famílias, a desativação de Ana é
permitida. Ana permanece na tabela, mas deixa de contar como proprietária ativa.
Consequentemente, Rui não pode ser despromovido a leitor da segunda família.
Reativar Ana permite essa mudança de papel, mantendo proprietários ativos nas duas.

## A consulta principal

O script [007](../database/scripts/007_create_active_family_owners.sql) cria a
vista `active_family_owners`, usada por este exercício e pelo teste de
revogações concorrentes. Aplicar 007 uma vez antes de repetir o exercício 006.
A vista centraliza o filtro: papel owner, participação não revogada e conta
não desativada. É uma consulta, não uma cópia dos dados, e não inicia transações.
Usa os privilégios de quem a consulta (`SQL SECURITY INVOKER`). Não concede
permissões de acesso à aplicação e não garante sozinha o último proprietário.

`NOT EXISTS` procura famílias em que não existe outro proprietário ativo.
A contagem dessas famílias tem de ser zero antes de desativar a conta.
Não basta contar todos os proprietários juntos: cada família precisa do seu.
As consultas excluem participações revogadas e contas desativadas.

`ROW_COUNT()` confirma se o UPDATE alterou uma linha ou se a condição o impediu.
Todos os dados fictícios são anulados pelo ROLLBACK; o último resultado confirma
que não restaram registos do exercício.

## O que falta para a aplicação

Este exercício valida casos sequenciais, numa única transação, com linhas
acabadas de criar. Não testa duas desativações simultâneas e não protege contra
outros comandos SQL que ignorem as condições.

Antes de implementar a API, será necessário definir um protocolo comum para
revogações, mudanças de papel e desativação. Esse protocolo deve estabilizar
as participações da conta, bloquear as famílias afetadas numa ordem consistente
e revalidar os proprietários ativos. O teste de concorrência do guia SQL 03
cobre apenas revogação numa família; não comprova estes novos caminhos.
Também faltam autenticação, autorização do autor da alteração e auditoria.

Pequeno exercício: deixa Rui como `editor` na segunda família, comentando apenas
o UPDATE que o promove a `owner`. A desativação de Ana deverá continuar impedida.
Algumas verificações seguintes devolverão `0`, porque os resultados esperados
do cenário original já não se aplicam. Mantém o ROLLBACK no fim.

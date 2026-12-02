# SQL 03 — Preservar o último proprietário

Esta etapa é um **exercício transacional**, não uma funcionalidade de segurança
concluída. O [script 005](../database/scripts/005_practice_last_owner.sql) usa
apenas dados fictícios e termina com ROLLBACK. Requer as tabelas dos scripts 001 e 003.

Uma família precisa de um proprietário ativo. O exercício começa com Ana como
única proprietária. A primeira tentativa de revogação altera zero linhas. Depois
acrescenta Rui como proprietário, reconta os membros ativos e permite revogar Ana.

## O que observar

1. Abrir o script no Workbench, numa ligação sem transação pendente.
2. Executar o ficheiro completo.
3. Confirmar três resultados com valor `1`: `last_owner_preserved`,
   `revocation_with_successor` e `exercise_rolled_back`.

`ROW_COUNT()` indica quantas linhas o UPDATE alterou. Guardamos esse resultado
imediatamente, porque outras instruções alteram o valor. Zero linhas não é um
erro SQL: neste caso significa que a condição impediu a revogação.

`SELECT ... FOR UPDATE` bloqueia a linha da família até ao fim da transação.
`READ COMMITTED` permite recontar usando os dados confirmados mais recentes.
Neste exemplo, a família é criada na própria transação e já está bloqueada;
o comando ilustra o passo necessário quando a família já existe.

## Limites e próxima etapa

Este exercício não testa concorrência e não impede um UPDATE direto diferente.
A futura aplicação terá de aplicar a regra a revogações, mudanças de papel,
remoções e desativação de contas. Desativar uma conta pode afetar várias famílias.
Será necessário definir uma ordem comum de bloqueios das contas e famílias,
validar a identidade e as permissões do autor e testar com duas ligações reais.
Bloquear apenas a família neste exercício não resolve todos esses casos.

Pequeno exercício: comenta o INSERT que acrescenta Rui como proprietário.
A segunda revogação também deverá alterar zero linhas e o resultado
`revocation_with_successor` deverá passar a `0`. Mantém o ROLLBACK no fim.

Referência: [leituras com bloqueio no MySQL 8](https://dev.mysql.com/doc/refman/8.0/en/innodb-locking-reads.html).

Validado no MySQL em 2 de dezembro de 2026: os três resultados devolveram 1.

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

O script 005, isolado, não testa concorrência e não impede um UPDATE direto diferente.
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

## Teste com duas ligações reais

O [teste de concorrência](../database/tests/Test-LastOwnerConcurrency.ps1) executa
duas tentativas de revogação numa família fictícia com dois proprietários.
Usa PowerShell 7 e o módulo `Microsoft.PowerShell.ThreadJob`.
Aplicar primeiro o script 007, que cria a vista `active_family_owners` usada
na contagem dos proprietários. O exercício 005 continua independente da vista.

```powershell
& .\database\tests\Test-LastOwnerConcurrency.ps1 -AdapterPath .\.local\Invoke-AfterLifeSql.ps1
```

O adaptador local não está no Git. Noutro computador, fornecer um ficheiro que
defina `Invoke-AfterLifeSql -Sql` e devolva `ExitStatus`, `Output` e `Error`,
abrindo e fechando uma sessão por chamada, sem expor credenciais. O adaptador
precisa de funcionar em thread jobs e fechar a ligação também em caso de erro.

1. A sessão A bloqueia a família, conta dois proprietários e revoga Ana.
2. A mantém a transação aberta durante oito segundos para permitir sobreposição.
3. B tenta bloquear a mesma família e espera pelo COMMIT de A.
4. B volta a contar, encontra apenas Rui e não o revoga.

O teste exige uma espera medida de pelo menos 250 ms em B. Se a máquina não
conseguir sobrepor as sessões, o resultado é inconclusivo, não uma aprovação.
Um bloqueio nomeado marca a prontidão de A apenas para sincronizar o teste;
não substitui o bloqueio da linha da família na regra de negócio.

Ao contrário dos exercícios de uma sessão, a preparação usa COMMIT para que
ambas as ligações vejam os mesmos dados. O bloco `finally` remove apenas os
registos identificados pelo UUID desta execução e compara as contagens das
quatro tabelas com as iniciais. Executar só em desenvolvimento, sem outras
escritas. Se o processo for terminado abruptamente, a limpeza pode não correr;
o identificador `Fixture ficticia` permite localizar os registos dessa execução.

**Resultado em 2 de dezembro de 2026:** A alterou uma linha, B esperou cerca de
6,38 segundos e alterou zero linhas. Rui permaneceu proprietário ativo. As
contagens finais foram `0:0:0:0`, iguais às iniciais.

Isto valida este protocolo de revogação entre duas sessões cooperantes. Ainda
não implementa autorização na API, nem testa despromoção, eliminação de contas
ou desativação que afete várias famílias. Esses caminhos devem seguir um
protocolo comum antes de a regra ser considerada completa.

Continuar com o [exercício SQL 04](SQL_LESSON_04.md), que estuda mudanças de
papel e desativação de uma conta em várias famílias, em casos sequenciais.

# Testes de integridade — famílias e pessoas

`Test-FamiliesPeople.ps1` testa as regras reais no MySQL, depois de aplicar o
script `001_create_families_people.sql`. Requer PowerShell 7.

Cada caso cria dados fictícios numa transação própria. Os casos válidos
terminam em `ROLLBACK`. Os casos negativos esperam um código MySQL específico;
o cliente deve parar no primeiro erro e fechar a sessão, anulando a transação
aberta. Não usar a opção `mysql --force` nem um adaptador que mantenha sessões
com transações pendentes entre testes.

O programa confirma que as contagens finais são iguais às iniciais. Os valores
de `AUTO_INCREMENT` podem avançar, mesmo com rollback. Executar os testes numa
base de desenvolvimento sem outras escritas concorrentes.

## Adaptador de execução

O teste recebe `-RunSql`, um scriptblock que recebe o texto SQL e devolve:

- `ExitStatus`: código de saída do cliente MySQL; zero indica sucesso.
- `Output`: stdout, sem cabeçalhos de colunas.
- `Error`: stderr, incluindo o código MySQL quando existir.

Cada chamada deve usar uma nova sessão MySQL ligada a `afterlife_dev`, com
saída `--batch --raw --skip-column-names` e codificação `utf8mb4`.
O adaptador não pode escrever credenciais na saída ou nos argumentos do processo.

Neste computador, o adaptador local já preparado usa SSH com validação da chave
do servidor e as credenciais cifradas do perfil Windows. A VM deve estar ligada.
A partir da pasta `AfterLife`, pode repetir-se a verificação assim:

```powershell
. .\.local\Invoke-AfterLifeSql.ps1
& .\database\tests\Test-FamiliesPeople.ps1 -RunSql {
    param($query)
    Invoke-AfterLifeSql -Sql $query
}
```

`.local/` está excluída do Git. Esse adaptador depende deste computador e não é
distribuído com o projeto. Noutro ambiente, fornecer um adaptador com o contrato
acima, usando o cliente MySQL e o método de autenticação desse ambiente.

## Último resultado

Em 30 de novembro de 2026, os **24 testes passaram** no MySQL `8.0.46`.
Contagens iniciais e finais: `families = 0`, `people = 0`.

## Contas e membros — SQL 02

Aplicar uma vez `003_create_users_memberships.sql`, depois do script 001.
O programa `Test-UsersMemberships.ps1` usa o mesmo contrato RunSql descrito acima:

```powershell
. .\.local\Invoke-AfterLifeSql.ps1
& .\database\tests\Test-UsersMemberships.ps1 -RunSql {
    param($query)
    Invoke-AfterLifeSql -Sql $query
}
```

Em 1 de dezembro de 2026, os **35 testes passaram** no MySQL 8.0.46.
Foram verificadas normalização e unicidade do email, coluna gerada, papéis,
FKs, datas e exclusão de participações revogadas/contas desativadas nas consultas.
Os casos negativos confirmam que a preparação terminou antes do erro esperado.
Contagens antes e depois: families/people/users/family_memberships = 0/0/0/0.
Estas consultas não constituem autorização na API nem garantem o último owner.

## Concorrência — último proprietário

`Test-LastOwnerConcurrency.ps1` acrescenta um teste com duas sessões reais.
Requer também `007_create_active_family_owners.sql`, aplicado uma vez.
O teste passou em 2 de dezembro de 2026: uma revogação foi aceite; a outra
esperou pelo bloqueio, recontou os proprietários e foi impedida pela condição.
Os dados fictícios temporariamente gravados foram removidos no fim.

Consultar o [guia SQL 03](../../docs/SQL_LESSON_03.md) para o comando, o contrato
do adaptador, a limpeza e os limites. Este teste não substitui os 59 testes de
integridade nem valida todos os caminhos de alteração de proprietários.

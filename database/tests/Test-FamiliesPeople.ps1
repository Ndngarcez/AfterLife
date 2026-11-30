# PowerShell 7. O adaptador RunSql deve abrir uma nova sessao mysql por chamada.
# Contrato: recebe SQL e devolve ExitStatus, Output e Error (sem credenciais).
param([Parameter(Mandatory)][scriptblock]$RunSql)

$ErrorActionPreference = 'Stop'
$sessionSql = @'
USE afterlife_dev;
SET SESSION time_zone = '+00:00';
SET SESSION sql_mode = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';
SET NAMES utf8mb4 COLLATE utf8mb4_0900_ai_ci;
'@
$fixtureSql = @'
START TRANSACTION;
INSERT INTO families (name) VALUES ('AfterLife - familia ficticia de teste');
SET @test_family_id = LAST_INSERT_ID();
'@
$countSql = 'SELECT CONCAT((SELECT COUNT(*) FROM families), '':'' , (SELECT COUNT(*) FROM people));'
$before = & $RunSql ($sessionSql + "`n" + $countSql)
if ($before.ExitStatus -ne 0) { throw "Nao foi possivel ler as contagens iniciais: $($before.Error)" }
$baselineCounts = $before.Output.Trim()

$cases = @(
    @{ Name='unknown_dates_and_default_status'; Sql="INSERT INTO people (family_id, full_name) VALUES (@test_family_id, 'Pessoa Exemplo'); SELECT birth_date IS NULL AND death_date IS NULL AND life_status = 'unknown' AND id > 0 FROM people WHERE id = LAST_INSERT_ID();" },
    @{ Name='repeated_names_are_allowed'; Sql="INSERT INTO people (family_id, full_name) VALUES (@test_family_id, 'Nome Exemplo'), (@test_family_id, 'Nome Exemplo'); SELECT COUNT(*) = 2 FROM people WHERE family_id = @test_family_id;" },
    @{ Name='unicode_and_apostrophe'; Sql="INSERT INTO people (family_id, full_name) VALUES (@test_family_id, 'Clara d''Exemplo 🌿'); SELECT HEX(full_name) = HEX('Clara d''Exemplo 🌿') FROM people WHERE id = LAST_INSERT_ID();" },
    @{ Name='partial_dates_without_invented_precision'; Sql="INSERT INTO people (family_id, full_name, birth_date_note, death_date_note, life_status) VALUES (@test_family_id, 'Pessoa Exemplo', 'Cerca de 1940', 'Cerca de 2010', 'deceased'); SELECT birth_date IS NULL AND death_date IS NULL FROM people WHERE id = LAST_INSERT_ID();" },
    @{ Name='valid_leap_day_and_equal_dates'; Sql="INSERT INTO people (family_id, full_name, birth_date, death_date, life_status) VALUES (@test_family_id, 'Pessoa Exemplo', '2000-02-29', '2000-02-29', 'deceased'); SELECT COUNT(*) = 1 FROM people WHERE family_id = @test_family_id;" },
    @{ Name='utc_defaults_and_automatic_update'; Sql="INSERT INTO people (family_id, full_name) VALUES (@test_family_id, 'Pessoa Exemplo'); SET @test_person_id = LAST_INSERT_ID(); UPDATE people SET updated_at = '2000-01-01 00:00:00' WHERE id = @test_person_id; UPDATE people SET occupation = 'Profissao ficticia' WHERE id = @test_person_id; SELECT ABS(TIMESTAMPDIFF(SECOND, created_at, UTC_TIMESTAMP(6))) < 10 AND ABS(TIMESTAMPDIFF(SECOND, updated_at, UTC_TIMESTAMP(6))) < 10 FROM people WHERE id = @test_person_id;" },
    @{ Name='datetime_after_2038'; Sql="INSERT INTO people (family_id, full_name, created_at, updated_at) VALUES (@test_family_id, 'Simulacao ficticia', '2040-01-01 00:00:00', '2040-01-01 00:00:00'); SELECT YEAR(created_at) = 2040 AND YEAR(updated_at) = 2040 FROM people WHERE id = LAST_INSERT_ID();" },
    @{ Name='empty_family_name'; ErrorCode=3819; Sql="INSERT INTO families (name) VALUES ('');" },
    @{ Name='spaces_only_family_name'; ErrorCode=3819; Sql="INSERT INTO families (name) VALUES ('   ');" },
    @{ Name='empty_person_name'; ErrorCode=3819; Sql="INSERT INTO people (family_id, full_name) VALUES (@test_family_id, '');" },
    @{ Name='spaces_only_person_name'; ErrorCode=3819; Sql="INSERT INTO people (family_id, full_name) VALUES (@test_family_id, '   ');" },
    @{ Name='missing_required_name'; ErrorCode=1048; Sql="INSERT INTO people (family_id, full_name) VALUES (@test_family_id, NULL);" },
    @{ Name='nonexistent_family'; ErrorCode=1452; Sql="DELETE FROM families WHERE id = @test_family_id; INSERT INTO people (family_id, full_name) VALUES (@test_family_id, 'Pessoa Exemplo');" },
    @{ Name='family_deletion_is_restricted'; ErrorCode=1451; Sql="INSERT INTO people (family_id, full_name) VALUES (@test_family_id, 'Pessoa Exemplo'); DELETE FROM families WHERE id = @test_family_id;" },
    @{ Name='invalid_life_status'; ErrorCode=3819; Sql="INSERT INTO people (family_id, full_name, life_status) VALUES (@test_family_id, 'Pessoa Exemplo', 'invalid');" },
    @{ Name='uppercase_life_status'; ErrorCode=3819; Sql="INSERT INTO people (family_id, full_name, life_status) VALUES (@test_family_id, 'Pessoa Exemplo', 'LIVING');" },
    @{ Name='trailing_space_in_life_status'; ErrorCode=3819; Sql="INSERT INTO people (family_id, full_name, life_status) VALUES (@test_family_id, 'Pessoa Exemplo', 'living ');" },
    @{ Name='death_before_birth'; ErrorCode=3819; Sql="INSERT INTO people (family_id, full_name, birth_date, death_date, life_status) VALUES (@test_family_id, 'Pessoa Exemplo', '1980-01-01', '1970-01-01', 'deceased');" },
    @{ Name='death_date_with_living_status'; ErrorCode=3819; Sql="INSERT INTO people (family_id, full_name, death_date, life_status) VALUES (@test_family_id, 'Pessoa Exemplo', '2020-01-01', 'living');" },
    @{ Name='death_date_with_unknown_status'; ErrorCode=3819; Sql="INSERT INTO people (family_id, full_name, death_date) VALUES (@test_family_id, 'Pessoa Exemplo', '2020-01-01');" },
    @{ Name='death_note_requires_deceased'; ErrorCode=3819; Sql="INSERT INTO people (family_id, full_name, death_date_note, life_status) VALUES (@test_family_id, 'Pessoa Exemplo', 'Cerca de 2010', 'living');" },
    @{ Name='invalid_calendar_date'; ErrorCode=1292; Sql="INSERT INTO people (family_id, full_name, birth_date) VALUES (@test_family_id, 'Pessoa Exemplo', '2001-02-29');" },
    @{ Name='zero_date'; ErrorCode=1292; Sql="INSERT INTO people (family_id, full_name, birth_date) VALUES (@test_family_id, 'Pessoa Exemplo', '0000-00-00');" },
    @{ Name='duplicate_primary_key'; ErrorCode=1062; Sql="INSERT INTO people (family_id, full_name) VALUES (@test_family_id, 'Pessoa Exemplo'); SET @test_person_id = LAST_INSERT_ID(); INSERT INTO people (id, family_id, full_name) VALUES (@test_person_id, @test_family_id, 'Outra Pessoa Exemplo');" }
)

$failures = [Collections.Generic.List[string]]::new()
foreach ($case in $cases) {
    $sql = $sessionSql + "`n" + $fixtureSql + "`n" + $case.Sql + "`nROLLBACK;"
    $result = & $RunSql $sql
    if ($case.ContainsKey('ErrorCode')) {
        $passed = $result.ExitStatus -ne 0 -and $result.Error -match ("ERROR " + $case.ErrorCode + '\b')
    } else {
        $passed = $result.ExitStatus -eq 0 -and $result.Output.Trim() -eq '1'
    }
    if ($passed) {
        Write-Output "PASS $($case.Name)"
    } else {
        $failures.Add($case.Name)
        Write-Output "FAIL $($case.Name): exit=$($result.ExitStatus); output=$($result.Output.Trim()); error=$($result.Error.Trim())"
    }
}

$after = & $RunSql ($sessionSql + "`n" + $countSql)
if ($after.ExitStatus -ne 0 -or $after.Output.Trim() -ne $baselineCounts) {
    throw 'As contagens finais diferem das iniciais ou nao foi possivel verifica-las. Investigar antes de continuar.'
}
if ($failures.Count) { throw "$($failures.Count) teste(s) falharam: $($failures -join ', ')" }
Write-Output "$($cases.Count) testes passaram; contagens preservadas: $baselineCounts."

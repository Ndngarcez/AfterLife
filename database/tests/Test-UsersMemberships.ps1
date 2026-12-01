# PowerShell 7. RunSql abre uma NOVA sessao mysql por chamada, sem --force.
# Recebe SQL; devolve ExitStatus, Output e Error, sem credenciais.
# Cada caso usa uma transacao: ROLLBACK em sucesso ou ao fechar a sessao com erro.
# Os AUTO_INCREMENT podem avancar mesmo com rollback; os testes nao dependem deles.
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
SET @test_email = CONCAT(UUID(), '@example.invalid');
INSERT INTO users (display_name, email, password_hash) VALUES ('Ana Exemplo', @test_email, NULL);
SET @test_user_id = LAST_INSERT_ID();
'@
$membershipSql = 'INSERT INTO family_memberships (family_id, user_id) VALUES (@test_family_id, @test_user_id);'
$countSql = @'
SELECT CONCAT(
    (SELECT COUNT(*) FROM families), ':',
    (SELECT COUNT(*) FROM people), ':',
    (SELECT COUNT(*) FROM users), ':',
    (SELECT COUNT(*) FROM family_memberships)
);
'@
$before = & $RunSql ($sessionSql + "`n" + $countSql)
if ($before.ExitStatus -ne 0) { throw "Nao foi possivel ler as contagens iniciais: $($before.Error)" }
$baselineCounts = $before.Output.Trim()
if ($baselineCounts -notmatch '^\d+:\d+:\d+:\d+$') { throw 'Formato inesperado das contagens iniciais.' }

$cases = @(
    @{ Name='user_defaults_and_nullable_hash'; Sql=@'
SELECT id > 0 AND password_hash IS NULL AND deactivated_at IS NULL
    AND HEX(normalized_email) = HEX(LOWER(TRIM(@test_email)))
    AND ABS(TIMESTAMPDIFF(SECOND, created_at, UTC_TIMESTAMP(6))) < 10
FROM users WHERE id = @test_user_id;
'@ },
    @{ Name='email_case_duplicate'; ErrorCode=1062; Sql="INSERT INTO users (display_name, email) VALUES ('Outra Pessoa Exemplo', UPPER(@test_email));" },
    @{ Name='email_surrounding_spaces_duplicate'; ErrorCode=1062; Sql="INSERT INTO users (display_name, email) VALUES ('Outra Pessoa Exemplo', CONCAT('  ', @test_email, '  '));" },
    @{ Name='email_update_recalculates_normalization'; Sql=@'
SET @changed_email = CONCAT('  NEW.', UPPER(UUID()), '@EXAMPLE.INVALID  ');
UPDATE users SET email = @changed_email WHERE id = @test_user_id;
SELECT HEX(email) = HEX(@changed_email)
    AND HEX(normalized_email) = HEX(LOWER(TRIM(@changed_email)))
FROM users WHERE id = @test_user_id;
'@ },
    @{ Name='email_update_normalized_collision'; ErrorCode=1062; SetupSql=@'
INSERT INTO users (display_name, email) VALUES ('Outra Pessoa Exemplo', CONCAT(UUID(), '@example.invalid'));
SET @other_user_id = LAST_INSERT_ID();
'@; Sql="UPDATE users SET email = CONCAT(' ', UPPER(@test_email), ' ') WHERE id = @other_user_id;" },
    @{ Name='email_accents_are_distinct'; Sql=@'
SET @accent_suffix = CONCAT(UUID(), '@example.invalid');
INSERT INTO users (display_name, email) VALUES ('Pessoa Exemplo', CONCAT('e', @accent_suffix));
SET @plain_user_id = LAST_INSERT_ID();
INSERT INTO users (display_name, email) VALUES ('Pessoa Exemplo', CONCAT('é', @accent_suffix));
SELECT COUNT(*) = 2 AND COUNT(DISTINCT normalized_email) = 2
FROM users WHERE id IN (@plain_user_id, LAST_INSERT_ID());
'@ },
    @{ Name='email_plus_tag_is_preserved'; Sql=@'
INSERT INTO users (display_name, email) VALUES ('Pessoa Exemplo', REPLACE(@test_email, '@', '+tag@'));
SELECT COUNT(*) = 2 AND COUNT(DISTINCT normalized_email) = 2
FROM users WHERE id IN (@test_user_id, LAST_INSERT_ID());
'@ },
    @{ Name='email_dots_are_preserved'; Sql=@'
INSERT INTO users (display_name, email) VALUES ('Pessoa Exemplo', INSERT(@test_email, 5, 0, '.'));
SELECT COUNT(*) = 2 AND COUNT(DISTINCT normalized_email) = 2
FROM users WHERE id IN (@test_user_id, LAST_INSERT_ID());
'@ },
    @{ Name='generated_email_cannot_be_inserted'; ErrorCode=3105; Sql="INSERT INTO users (display_name, email, normalized_email) VALUES ('Pessoa Exemplo', CONCAT(UUID(), '@example.invalid'), 'forced@example.invalid');" },
    @{ Name='generated_email_cannot_be_updated'; ErrorCode=3105; Sql="UPDATE users SET normalized_email = 'forced@example.invalid' WHERE id = @test_user_id;" },
    @{ Name='empty_display_name'; ErrorCode=3819; Sql="UPDATE users SET display_name = '' WHERE id = @test_user_id;" },
    @{ Name='spaces_only_display_name'; ErrorCode=3819; Sql="UPDATE users SET display_name = '   ' WHERE id = @test_user_id;" },
    @{ Name='null_display_name'; ErrorCode=1048; Sql='UPDATE users SET display_name = NULL WHERE id = @test_user_id;' },
    @{ Name='empty_email'; ErrorCode=3819; Sql="UPDATE users SET email = '' WHERE id = @test_user_id;" },
    @{ Name='spaces_only_email'; ErrorCode=3819; Sql="UPDATE users SET email = '   ' WHERE id = @test_user_id;" },
    @{ Name='null_email'; ErrorCode=1048; Sql='UPDATE users SET email = NULL WHERE id = @test_user_id;' },
    @{ Name='empty_password_hash'; ErrorCode=3819; Sql="UPDATE users SET password_hash = '' WHERE id = @test_user_id;" },
    @{ Name='spaces_only_password_hash'; ErrorCode=3819; Sql="UPDATE users SET password_hash = '   ' WHERE id = @test_user_id;" },
    @{ Name='membership_defaults'; SetupSql=$membershipSql; Sql=@'
SELECT HEX(role) = HEX('viewer') AND revoked_at IS NULL
    AND ABS(TIMESTAMPDIFF(SECOND, joined_at, UTC_TIMESTAMP(6))) < 10
FROM family_memberships WHERE family_id = @test_family_id AND user_id = @test_user_id;
'@ },
    @{ Name='all_exact_roles_are_valid'; SetupSql=$membershipSql; Sql=@'
UPDATE family_memberships SET role = 'owner' WHERE family_id = @test_family_id AND user_id = @test_user_id;
SET @owner_valid = (SELECT HEX(role) = HEX('owner') FROM family_memberships WHERE family_id = @test_family_id AND user_id = @test_user_id);
UPDATE family_memberships SET role = 'editor' WHERE family_id = @test_family_id AND user_id = @test_user_id;
SET @editor_valid = (SELECT HEX(role) = HEX('editor') FROM family_memberships WHERE family_id = @test_family_id AND user_id = @test_user_id);
UPDATE family_memberships SET role = 'viewer' WHERE family_id = @test_family_id AND user_id = @test_user_id;
SELECT @owner_valid AND @editor_valid AND HEX(role) = HEX('viewer')
FROM family_memberships WHERE family_id = @test_family_id AND user_id = @test_user_id;
'@ },
    @{ Name='uppercase_role_is_rejected'; SetupSql=$membershipSql; ErrorCode=3819; Sql="UPDATE family_memberships SET role = 'OWNER' WHERE family_id = @test_family_id AND user_id = @test_user_id;" },
    @{ Name='trailing_space_role_is_rejected'; SetupSql=$membershipSql; ErrorCode=3819; Sql="UPDATE family_memberships SET role = 'viewer ' WHERE family_id = @test_family_id AND user_id = @test_user_id;" },
    @{ Name='unknown_role_is_rejected'; SetupSql=$membershipSql; ErrorCode=3819; Sql="UPDATE family_memberships SET role = 'admin' WHERE family_id = @test_family_id AND user_id = @test_user_id;" },
    @{ Name='nonexistent_user'; SetupSql='DELETE FROM users WHERE id = @test_user_id;'; ErrorCode=1452; Sql=$membershipSql },
    @{ Name='nonexistent_family'; SetupSql='DELETE FROM families WHERE id = @test_family_id;'; ErrorCode=1452; Sql=$membershipSql },
    @{ Name='duplicate_family_user_pair'; SetupSql=$membershipSql; ErrorCode=1062; Sql=$membershipSql },
    @{ Name='user_deletion_is_restricted'; SetupSql=$membershipSql; ErrorCode=1451; Sql='DELETE FROM users WHERE id = @test_user_id;' },
    @{ Name='user_id_update_is_restricted'; ErrorCode=1451; SetupSql=($membershipSql + @'

INSERT INTO users (display_name, email) VALUES ('Id temporario', CONCAT(UUID(), '@example.invalid'));
SET @unused_user_id = LAST_INSERT_ID();
DELETE FROM users WHERE id = @unused_user_id;
'@); Sql='UPDATE users SET id = @unused_user_id WHERE id = @test_user_id;' },
    @{ Name='family_deletion_is_restricted'; SetupSql=$membershipSql; ErrorCode=1451; Sql='DELETE FROM families WHERE id = @test_family_id;' },
    @{ Name='family_id_update_is_restricted'; ErrorCode=1451; SetupSql=($membershipSql + @'

INSERT INTO families (name) VALUES ('Id temporario');
SET @unused_family_id = LAST_INSERT_ID();
DELETE FROM families WHERE id = @unused_family_id;
'@); Sql='UPDATE families SET id = @unused_family_id WHERE id = @test_family_id;' },
    @{ Name='many_to_many_families_and_users'; SetupSql=$membershipSql; Sql=@'
INSERT INTO families (name) VALUES ('Outra familia ficticia');
SET @other_family_id = LAST_INSERT_ID();
INSERT INTO users (display_name, email) VALUES ('Outra Pessoa Exemplo', CONCAT(UUID(), '@example.invalid'));
SET @other_user_id = LAST_INSERT_ID();
INSERT INTO family_memberships (family_id, user_id, role) VALUES
    (@test_family_id, @other_user_id, 'editor'),
    (@other_family_id, @test_user_id, 'owner'),
    (@other_family_id, @other_user_id, 'viewer');
SELECT COUNT(*) = 4 AND COUNT(DISTINCT family_id) = 2 AND COUNT(DISTINCT user_id) = 2
FROM family_memberships WHERE family_id IN (@test_family_id, @other_family_id);
'@ },
    @{ Name='deactivation_before_creation_is_rejected'; ErrorCode=3819; Sql='UPDATE users SET deactivated_at = created_at - INTERVAL 1 MICROSECOND WHERE id = @test_user_id;' },
    @{ Name='revocation_before_joining_is_rejected'; SetupSql=$membershipSql; ErrorCode=3819; Sql='UPDATE family_memberships SET revoked_at = joined_at - INTERVAL 1 MICROSECOND WHERE family_id = @test_family_id AND user_id = @test_user_id;' },
    @{ Name='equal_microsecond_dates_and_after_2038'; SetupSql=$membershipSql; Sql=@'
UPDATE users SET created_at = '2040-01-01 12:00:00.123456', deactivated_at = '2040-01-01 12:00:00.123456' WHERE id = @test_user_id;
UPDATE family_memberships SET joined_at = '2040-01-01 12:00:00.123456', revoked_at = '2040-01-01 12:00:00.123456'
WHERE family_id = @test_family_id AND user_id = @test_user_id;
SELECT u.created_at = u.deactivated_at AND m.joined_at = m.revoked_at
    AND YEAR(u.created_at) = 2040 AND MICROSECOND(u.created_at) = 123456 AND MICROSECOND(m.joined_at) = 123456
FROM users AS u JOIN family_memberships AS m ON m.user_id = u.id
WHERE m.family_id = @test_family_id AND u.id = @test_user_id;
'@ },
    @{ Name='active_members_exclude_revoked_and_deactivated'; SetupSql=$membershipSql; Sql=@'
INSERT INTO users (display_name, email) VALUES ('Membro revogado ficticio', CONCAT(UUID(), '@example.invalid'));
SET @revoked_user_id = LAST_INSERT_ID();
INSERT INTO family_memberships (family_id, user_id, joined_at, revoked_at)
VALUES (@test_family_id, @revoked_user_id, '2000-01-01', '2000-01-02');
INSERT INTO users (display_name, email, created_at, deactivated_at)
VALUES ('Conta desativada ficticia', CONCAT(UUID(), '@example.invalid'), '2000-01-01', '2000-01-02');
SET @deactivated_user_id = LAST_INSERT_ID();
INSERT INTO family_memberships (family_id, user_id) VALUES (@test_family_id, @deactivated_user_id);
SELECT COUNT(*) = 1 AND MIN(u.id) = @test_user_id
    AND (SELECT COUNT(*) FROM family_memberships WHERE family_id = @test_family_id) = 3
FROM family_memberships AS m JOIN users AS u ON u.id = m.user_id
WHERE m.family_id = @test_family_id AND m.revoked_at IS NULL AND u.deactivated_at IS NULL;
'@ }
)

$failures = [Collections.Generic.List[string]]::new()
foreach ($case in $cases) {
    # O marcador prova que as insercoes de preparacao terminaram antes do erro esperado.
    # Assim, um erro com o mesmo codigo durante a fixture nao passa o teste.
    $setupSql = if ($case.ContainsKey('SetupSql')) { $case.SetupSql } else { '' }
    $markerSql = if ($case.ContainsKey('ErrorCode')) { "SELECT 'FIXTURE_READY';" } else { '' }
    $sql = $sessionSql + "`n" + $fixtureSql + "`n" + $setupSql + "`n" + $markerSql + "`n" + $case.Sql + "`nROLLBACK;"
    $result = & $RunSql $sql
    if ($case.ContainsKey('ErrorCode')) {
        $passed = $result.ExitStatus -ne 0 -and $result.Output.Trim() -eq 'FIXTURE_READY' -and
            $result.Error -match ("ERROR " + $case.ErrorCode + '\b')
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
    throw 'As contagens finais de families, people, users ou family_memberships diferem das iniciais ou nao foi possivel verifica-las.'
}
if ($failures.Count) { throw "$($failures.Count) teste(s) falharam: $($failures -join ', ')" }
Write-Output "$($cases.Count) testes passaram; contagens preservadas (families:people:users:family_memberships): $baselineCounts."

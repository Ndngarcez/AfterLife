# PowerShell 7 + Microsoft.PowerShell.ThreadJob.
# AdapterPath define Invoke-AfterLifeSql -Sql, com uma nova sessao por chamada.
# Apenas numa base de desenvolvimento sem outras escritas durante o teste.
param([Parameter(Mandatory)][string]$AdapterPath)
$ErrorActionPreference = 'Stop'
$AdapterPath = (Resolve-Path -LiteralPath $AdapterPath).Path
. $AdapterPath
Get-Command Start-ThreadJob -ErrorAction Stop | Out-Null

function Invoke-CheckedSql([string]$Sql) {
    $result = Invoke-AfterLifeSql -Sql $Sql
    if ($result.ExitStatus -ne 0) { throw "Erro MySQL: $($result.Error)" }
    return $result.Output.Trim()
}

$session = @'
USE afterlife_dev;
SET SESSION time_zone = '+00:00';
SET SESSION sql_mode = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';
SET NAMES utf8mb4 COLLATE utf8mb4_0900_ai_ci;
SET SESSION innodb_lock_wait_timeout = 15;
'@
$tag = 'afterlife-concurrency-' + [guid]::NewGuid().ToString('N')
$emailA = $tag + '.a@example.invalid'
$emailB = $tag + '.b@example.invalid'
$countSql = 'SELECT CONCAT((SELECT COUNT(*) FROM families),'':'',(SELECT COUNT(*) FROM people),'':'',(SELECT COUNT(*) FROM users),'':'',(SELECT COUNT(*) FROM family_memberships));'
$baseline = Invoke-CheckedSql ($session + "`n" + $countSql)
if ($baseline -notmatch '^\d+:\d+:\d+:\d+$') { throw 'Contagens iniciais invalidas.' }
$jobs = @()
Write-Output "Fixture ficticia: $tag"
try {
    # COMMIT e necessario: ambas as sessoes precisam de ver a mesma fixture.
    $ids = Invoke-CheckedSql ($session + @"

START TRANSACTION;
INSERT INTO families (name) VALUES ('$tag');
SET @family = LAST_INSERT_ID();
INSERT INTO users (display_name,email) VALUES ('Ana Exemplo','$emailA');
SET @ana = LAST_INSERT_ID();
INSERT INTO users (display_name,email) VALUES ('Rui Exemplo','$emailB');
SET @rui = LAST_INSERT_ID();
INSERT INTO family_memberships (family_id,user_id,role)
VALUES (@family,@ana,'owner'),(@family,@rui,'owner');
COMMIT;
SELECT CONCAT(@family,':',@ana,':',@rui);
"@)
    if ($ids -notmatch '^(\d+):(\d+):(\d+)$') { throw 'IDs da fixture invalidos.' }
    $familyId = [long]$Matches[1]
    $userA = [long]$Matches[2]
    $userB = [long]$Matches[3]

    # A mesma familia serializa as duas tentativas. READ COMMITTED permite que B
    # veja o COMMIT de A depois de adquirir o bloqueio, em vez de um snapshot antigo.
    $guard = @"
SELECT COUNT(*) INTO @owners FROM family_memberships fm JOIN users u ON u.id=fm.user_id
WHERE fm.family_id=$familyId AND fm.role='owner' AND fm.revoked_at IS NULL AND u.deactivated_at IS NULL;
UPDATE family_memberships SET revoked_at=CURRENT_TIMESTAMP(6)
WHERE family_id=$familyId AND user_id=@target AND role='owner' AND revoked_at IS NULL AND @owners>1;
SET @changed=ROW_COUNT();
"@
    $sqlA = $session + @"

SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
START TRANSACTION;
SELECT id INTO @family FROM families WHERE id=$familyId FOR UPDATE;
SET @target=$userA;
$guard
-- Marcador de sincronizacao do teste; nao faz parte do protocolo da aplicacao.
SET @marker=GET_LOCK('$tag',0);
DO SLEEP(8);
COMMIT;
DO RELEASE_LOCK('$tag');
SELECT CONCAT(@changed,':',@marker);
"@
    $sqlB = $session + @"

SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
START TRANSACTION;
SET @started=NOW(6);
SELECT id INTO @family FROM families WHERE id=$familyId FOR UPDATE;
SET @wait_us=TIMESTAMPDIFF(MICROSECOND,@started,NOW(6));
SET @target=$userB;
$guard
COMMIT;
SELECT CONCAT(@changed,':',@wait_us);
"@
    $worker = {
        param($path,$sql)
        $ErrorActionPreference='Stop'
        . $path
        Invoke-AfterLifeSql -Sql $sql
    }
    $jobA = Start-ThreadJob -ScriptBlock $worker -ArgumentList $AdapterPath,$sqlA
    $jobs += $jobA
    $deadline = [DateTime]::UtcNow.AddSeconds(15)
    $ready = $false
    do {
        $ready = (Invoke-CheckedSql "SELECT IS_USED_LOCK('$tag') IS NOT NULL;") -eq '1'
        if ($ready) { break }
        if ($jobA.State -in @('Completed','Failed','Stopped')) { break }
        Start-Sleep -Milliseconds 100
    } while ([DateTime]::UtcNow -lt $deadline)
    if (-not $ready) { throw 'A nao confirmou o bloqueio; teste inconclusivo.' }
    $jobB = Start-ThreadJob -ScriptBlock $worker -ArgumentList $AdapterPath,$sqlB
    $jobs += $jobB
    $null = $jobs | Wait-Job -Timeout 45
    if (@($jobs | Where-Object State -ne 'Completed').Count) { throw 'Sessoes nao terminaram dentro do limite.' }
    $resultA = Receive-Job $jobA -ErrorAction Stop
    $resultB = Receive-Job $jobB -ErrorAction Stop
    if ($resultA.ExitStatus -ne 0 -or $resultA.Output.Trim() -ne '1:1') { throw "Resultado inesperado em A: $($resultA.Error) $($resultA.Output)" }
    if ($resultB.ExitStatus -ne 0 -or $resultB.Output.Trim() -notmatch '^0:(\d+)$') { throw "Resultado inesperado em B: $($resultB.Error) $($resultB.Output)" }
    $waitMicroseconds = [long]$Matches[1]
    if ($waitMicroseconds -lt 250000) { throw 'Espera inferior a 250ms: sobreposicao insuficiente; teste inconclusivo.' }
    $remaining = Invoke-CheckedSql ($session + "`nSELECT COUNT(*)=1 AND MIN(fm.user_id)=$userB FROM family_memberships fm JOIN users u ON u.id=fm.user_id WHERE fm.family_id=$familyId AND fm.role='owner' AND fm.revoked_at IS NULL AND u.deactivated_at IS NULL;")
    if ($remaining -ne '1') { throw 'O proprietario esperado nao foi preservado.' }
    Write-Output "PASS: A revogou 1 membro; B esperou $waitMicroseconds microssegundos e revogou 0; Rui permanece owner."
} finally {
    # Parar as sessoes antes da limpeza; o adaptador deve fechar ligacoes no finally.
    foreach ($job in $jobs) {
        if ($job.State -notin @('Completed','Failed','Stopped')) { Stop-Job $job }
        Remove-Job $job -Force
    }
    $null = Invoke-CheckedSql ($session + @"

START TRANSACTION;
DELETE fm FROM family_memberships fm JOIN families f ON f.id=fm.family_id
JOIN users u ON u.id=fm.user_id
WHERE f.name='$tag' AND u.email IN ('$emailA','$emailB');
DELETE FROM families WHERE name='$tag';
DELETE FROM users WHERE email IN ('$emailA','$emailB');
COMMIT;
"@)
    $after = Invoke-CheckedSql ($session + "`n" + $countSql)
    if ($after -ne $baseline) { throw "Contagens alteradas; investigar fixture $tag antes de repetir." }
    Write-Output "Limpeza confirmada; contagens preservadas: $baseline."
}

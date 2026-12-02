-- Exercicio, nao um mecanismo global de autorizacao.
-- Requer 001 e 003. Executar completo numa ligacao sem transacao pendente.
-- Todos os dados sao ficticios; termina com ROLLBACK.
USE afterlife_dev;
SET SESSION time_zone = '+00:00';
SET SESSION sql_mode = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';
SET NAMES utf8mb4 COLLATE utf8mb4_0900_ai_ci;
-- Aplica-se apenas a proxima transacao, nao altera o isolamento global.
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
START TRANSACTION;
INSERT INTO families (name) VALUES ('Familia ficticia - ultimo proprietario');
SET @owner_family = LAST_INSERT_ID();
INSERT INTO users (display_name, email) VALUES ('Ana Exemplo', CONCAT(UUID(), '@example.invalid'));
SET @owner_ana = LAST_INSERT_ID();
INSERT INTO users (display_name, email) VALUES ('Rui Exemplo', CONCAT(UUID(), '@example.invalid'));
SET @owner_rui = LAST_INSERT_ID();
INSERT INTO family_memberships (family_id, user_id, role)
VALUES (@owner_family, @owner_ana, 'owner');

-- Todos os futuros caminhos de escrita terao de seguir um protocolo comum.
-- A familia acabada de inserir ja esta bloqueada nesta transacao; a leitura
-- abaixo torna explicito o passo necessario para uma familia existente.
SELECT id INTO @locked_owner_family FROM families WHERE id = @owner_family FOR UPDATE;
SELECT COUNT(*) INTO @active_owners
FROM family_memberships AS fm JOIN users AS u ON u.id = fm.user_id
WHERE fm.family_id = @owner_family AND fm.role = 'owner'
  AND fm.revoked_at IS NULL AND u.deactivated_at IS NULL;

-- A condicao impede a alteracao quando so existe um owner ativo.
UPDATE family_memberships SET revoked_at = CURRENT_TIMESTAMP(6)
WHERE family_id = @owner_family AND user_id = @owner_ana
  AND role = 'owner' AND revoked_at IS NULL AND @active_owners > 1;
SET @blocked_rows = ROW_COUNT();
SELECT 'last_owner_preserved', @blocked_rows = 0 AND EXISTS (
    SELECT 1 FROM family_memberships
    WHERE family_id = @owner_family AND user_id = @owner_ana AND revoked_at IS NULL
);

INSERT INTO family_memberships (family_id, user_id, role)
VALUES (@owner_family, @owner_rui, 'owner');
-- Recontar: nao reutilizar o valor calculado antes da nova associacao.
SELECT COUNT(*) INTO @active_owners
FROM family_memberships AS fm JOIN users AS u ON u.id = fm.user_id
WHERE fm.family_id = @owner_family AND fm.role = 'owner'
  AND fm.revoked_at IS NULL AND u.deactivated_at IS NULL;
UPDATE family_memberships SET revoked_at = CURRENT_TIMESTAMP(6)
WHERE family_id = @owner_family AND user_id = @owner_ana
  AND role = 'owner' AND revoked_at IS NULL AND @active_owners > 1;
SET @changed_rows = ROW_COUNT();
SELECT 'revocation_with_successor', @changed_rows = 1 AND COUNT(*) = 1
FROM family_memberships AS fm JOIN users AS u ON u.id = fm.user_id
WHERE fm.family_id = @owner_family AND fm.role = 'owner'
  AND fm.revoked_at IS NULL AND u.deactivated_at IS NULL;

ROLLBACK;
SELECT 'exercise_rolled_back',
    NOT EXISTS (SELECT 1 FROM families WHERE id = @owner_family)
    AND NOT EXISTS (SELECT 1 FROM users WHERE id IN (@owner_ana, @owner_rui))
    AND NOT EXISTS (SELECT 1 FROM family_memberships WHERE family_id = @owner_family);

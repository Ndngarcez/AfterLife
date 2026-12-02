-- Exercicio isolado; nao substitui autorizacao nem um protocolo concorrente completo.
-- Requer 001 e 003. Executar completo, sem transacao pendente, so em desenvolvimento.
USE afterlife_dev;
SET SESSION time_zone = '+00:00';
SET SESSION sql_mode = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';
SET NAMES utf8mb4 COLLATE utf8mb4_0900_ai_ci;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
START TRANSACTION;
INSERT INTO users (display_name,email) VALUES ('Ana Exemplo',CONCAT(UUID(),'@example.invalid'));
SET @ana=LAST_INSERT_ID();
INSERT INTO users (display_name,email) VALUES ('Rui Exemplo',CONCAT(UUID(),'@example.invalid'));
SET @rui=LAST_INSERT_ID();
INSERT INTO families (name) VALUES ('Familia ficticia A - desativacao');
SET @fa=LAST_INSERT_ID();
INSERT INTO families (name) VALUES ('Familia ficticia B - desativacao');
SET @fb=LAST_INSERT_ID();
INSERT INTO family_memberships (family_id,user_id,role)
VALUES (@fa,@ana,'owner'),(@fb,@ana,'owner'),(@fa,@rui,'owner');

-- As linhas novas ja estao bloqueadas nesta transacao. Isto NAO testa concorrencia.
-- Procurar familias em que Ana e owner ativo e nao existe outro owner ativo.
SELECT COUNT(*) INTO @unsafe_families
FROM family_memberships mine
WHERE mine.user_id=@ana AND mine.role='owner' AND mine.revoked_at IS NULL
  AND NOT EXISTS (
    SELECT 1 FROM family_memberships other JOIN users u ON u.id=other.user_id
    WHERE other.family_id=mine.family_id AND other.user_id<>@ana
      AND other.role='owner' AND other.revoked_at IS NULL AND u.deactivated_at IS NULL
  );
UPDATE users SET deactivated_at=CURRENT_TIMESTAMP(6)
WHERE id=@ana AND deactivated_at IS NULL AND @unsafe_families=0;
SET @changed=ROW_COUNT();
SELECT 'deactivation_blocked_for_one_unsafe_family', @changed=0 AND @unsafe_families=1;

-- Um editor na familia B nao substitui um proprietario.
INSERT INTO family_memberships (family_id,user_id,role) VALUES (@fb,@rui,'editor');
SELECT 'editor_is_not_an_owner', COUNT(*)=1
FROM family_memberships fm JOIN users u ON u.id=fm.user_id
WHERE fm.family_id=@fb AND fm.role='owner' AND fm.revoked_at IS NULL AND u.deactivated_at IS NULL;
UPDATE family_memberships SET role='owner' WHERE family_id=@fb AND user_id=@rui;

-- Reavaliar todas as familias imediatamente antes da alteracao.
SELECT COUNT(*) INTO @unsafe_families
FROM family_memberships mine
WHERE mine.user_id=@ana AND mine.role='owner' AND mine.revoked_at IS NULL
  AND NOT EXISTS (
    SELECT 1 FROM family_memberships other JOIN users u ON u.id=other.user_id
    WHERE other.family_id=mine.family_id AND other.user_id<>@ana
      AND other.role='owner' AND other.revoked_at IS NULL AND u.deactivated_at IS NULL
  );
UPDATE users SET deactivated_at=CURRENT_TIMESTAMP(6)
WHERE id=@ana AND deactivated_at IS NULL AND @unsafe_families=0;
SET @changed=ROW_COUNT();
SELECT 'deactivation_allowed_with_successors', @changed=1 AND @unsafe_families=0;

-- Ana desativada nao conta como proprietaria de substituicao.
SELECT COUNT(*) INTO @owners FROM family_memberships fm JOIN users u ON u.id=fm.user_id
WHERE fm.family_id=@fb AND fm.role='owner' AND fm.revoked_at IS NULL AND u.deactivated_at IS NULL;
UPDATE family_memberships SET role='viewer'
WHERE family_id=@fb AND user_id=@rui AND role='owner' AND revoked_at IS NULL AND @owners>1;
SET @changed=ROW_COUNT();
SELECT 'last_active_owner_demotion_blocked', @changed=0 AND @owners=1;

UPDATE users SET deactivated_at=NULL WHERE id=@ana;
SELECT COUNT(*) INTO @owners FROM family_memberships fm JOIN users u ON u.id=fm.user_id
WHERE fm.family_id=@fb AND fm.role='owner' AND fm.revoked_at IS NULL AND u.deactivated_at IS NULL;
UPDATE family_memberships SET role='viewer'
WHERE family_id=@fb AND user_id=@rui AND role='owner' AND revoked_at IS NULL AND @owners>1;
SET @changed=ROW_COUNT();
SELECT 'demotion_allowed_with_active_successor', @changed=1 AND @owners=2;
SELECT 'both_families_keep_active_owners', COUNT(DISTINCT fm.family_id)=2
FROM family_memberships fm JOIN users u ON u.id=fm.user_id
WHERE fm.family_id IN (@fa,@fb) AND fm.role='owner' AND fm.revoked_at IS NULL AND u.deactivated_at IS NULL;
ROLLBACK;
SELECT 'exercise_rolled_back',
NOT EXISTS (SELECT 1 FROM users WHERE id IN (@ana,@rui))
AND NOT EXISTS (SELECT 1 FROM families WHERE id IN (@fa,@fb))
AND NOT EXISTS (SELECT 1 FROM family_memberships WHERE family_id IN (@fa,@fb));

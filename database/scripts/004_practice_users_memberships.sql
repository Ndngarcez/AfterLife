-- Exercicio repetivel: dados inteiramente ficticios, anulados no fim.
-- Executar o ficheiro completo na mesma ligacao, depois dos scripts 001 e 003.
-- As consultas demonstram filtros; nao implementam autorizacao na aplicacao.
-- A regra de manter um owner ativo por familia ainda nao esta implementada.
USE afterlife_dev;
SET SESSION time_zone = '+00:00';
SET SESSION sql_mode = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';
SET NAMES utf8mb4 COLLATE utf8mb4_0900_ai_ci;

-- O prefixo UUID distingue esta execucao de outros exercicios.
-- example.invalid e reservado para exemplos; nao representa um destinatario real.
SET @membership_practice_prefix = CONCAT(REPLACE(UUID(), '-', ''), '.');

START TRANSACTION;

INSERT INTO families (name, description)
VALUES ('Familia Exemplo A - membros', 'Dados ficticios para aprendizagem.');
SET @membership_practice_family_a = LAST_INSERT_ID();

INSERT INTO families (name, description)
VALUES ('Familia Exemplo B - membros', 'Espaco ficticio para estudar a relacao muitos-para-muitos.');
SET @membership_practice_family_b = LAST_INSERT_ID();

-- Nao inserir password_hash: as contas de exemplo nao possuem credenciais.
-- Os espacos e as maiusculas demonstram a politica de normalizacao escolhida.
INSERT INTO users (display_name, email)
VALUES ('Ana Exemplo', CONCAT('  ', @membership_practice_prefix, 'Ana@example.invalid  '));
SET @membership_practice_owner_id = LAST_INSERT_ID();

INSERT INTO users (display_name, email)
VALUES ('Rui Exemplo', CONCAT(@membership_practice_prefix, 'Rui@example.invalid'));
SET @membership_practice_editor_id = LAST_INSERT_ID();

INSERT INTO users (display_name, email)
VALUES ('Clara Exemplo', CONCAT(@membership_practice_prefix, 'Clara@example.invalid'));
SET @membership_practice_owner_b_id = LAST_INSERT_ID();

SELECT display_name, email, normalized_email, password_hash IS NULL AS password_not_configured
FROM users
WHERE id IN (@membership_practice_owner_id, @membership_practice_editor_id, @membership_practice_owner_b_id)
ORDER BY id;

INSERT INTO family_memberships (family_id, user_id, role)
VALUES (@membership_practice_family_a, @membership_practice_owner_id, 'owner');

-- Clara e a proprietaria de B; ambas as familias do exemplo mantem um owner.
INSERT INTO family_memberships (family_id, user_id, role)
VALUES (@membership_practice_family_b, @membership_practice_owner_b_id, 'owner');

-- O papel omitido usa o DEFAULT 'viewer'. Ana participa em duas familias.
INSERT INTO family_memberships (family_id, user_id)
VALUES (@membership_practice_family_b, @membership_practice_owner_id);

INSERT INTO family_memberships (family_id, user_id, role)
VALUES (@membership_practice_family_a, @membership_practice_editor_id, 'editor');

-- JOIN das tres tabelas: resultado esperado 4 associacoes.
SELECT
    f.name AS family_name,
    u.display_name,
    fm.role,
    fm.joined_at,
    fm.revoked_at
FROM family_memberships AS fm
INNER JOIN families AS f ON f.id = fm.family_id
INNER JOIN users AS u ON u.id = fm.user_id
WHERE fm.family_id IN (@membership_practice_family_a, @membership_practice_family_b)
  AND fm.user_id IN (@membership_practice_owner_id, @membership_practice_editor_id, @membership_practice_owner_b_id)
ORDER BY f.id, u.id;

-- Apenas associacoes nao revogadas de contas nao desativadas: 4 linhas.
SELECT f.name AS family_name, u.display_name, fm.role
FROM family_memberships AS fm
INNER JOIN families AS f ON f.id = fm.family_id
INNER JOIN users AS u ON u.id = fm.user_id
WHERE fm.family_id IN (@membership_practice_family_a, @membership_practice_family_b)
  AND fm.user_id IN (@membership_practice_owner_id, @membership_practice_editor_id, @membership_practice_owner_b_id)
  AND fm.revoked_at IS NULL
  AND u.deactivated_at IS NULL
ORDER BY f.id, u.id;

-- Revogar o editor nao apaga a conta nem a associacao historica.
UPDATE family_memberships
SET revoked_at = CURRENT_TIMESTAMP(6)
WHERE family_id = @membership_practice_family_a
  AND user_id = @membership_practice_editor_id;

-- Agora aparecem as duas associacoes de Ana e a de Clara: 3 linhas, sem Rui.
SELECT f.name AS family_name, u.display_name, fm.role
FROM family_memberships AS fm
INNER JOIN families AS f ON f.id = fm.family_id
INNER JOIN users AS u ON u.id = fm.user_id
WHERE fm.family_id IN (@membership_practice_family_a, @membership_practice_family_b)
  AND fm.user_id IN (@membership_practice_owner_id, @membership_practice_editor_id, @membership_practice_owner_b_id)
  AND fm.revoked_at IS NULL
  AND u.deactivated_at IS NULL
ORDER BY f.id, u.id;

-- Reativar apenas a associacao do editor para testar o outro filtro.
UPDATE family_memberships
SET revoked_at = NULL
WHERE family_id = @membership_practice_family_a
  AND user_id = @membership_practice_editor_id;

-- Desativar a conta do editor; os owners de A e B continuam ativos.
UPDATE users
SET deactivated_at = CURRENT_TIMESTAMP(6)
WHERE id = @membership_practice_editor_id;

-- Rui continua excluido, mesmo com a associacao nao revogada: 3 linhas.
SELECT f.name AS family_name, u.display_name, fm.role
FROM family_memberships AS fm
INNER JOIN families AS f ON f.id = fm.family_id
INNER JOIN users AS u ON u.id = fm.user_id
WHERE fm.family_id IN (@membership_practice_family_a, @membership_practice_family_b)
  AND fm.user_id IN (@membership_practice_owner_id, @membership_practice_editor_id, @membership_practice_owner_b_id)
  AND fm.revoked_at IS NULL
  AND u.deactivated_at IS NULL
ORDER BY f.id, u.id;

-- Confirmar a causa da exclusao: revoked_at fica NULL e deactivated_at preenchido.
SELECT u.display_name, fm.role, fm.revoked_at, u.deactivated_at
FROM family_memberships AS fm
INNER JOIN users AS u ON u.id = fm.user_id
WHERE fm.family_id = @membership_practice_family_a
  AND fm.user_id = @membership_practice_editor_id;

-- Desfaz todos os INSERTs e UPDATEs; os numeros AUTO_INCREMENT nao sao recuperados.
ROLLBACK;

-- As tres contagens devem devolver 0: nada deste exercicio ficou guardado.
SELECT COUNT(*) AS remaining_practice_families
FROM families
WHERE id IN (@membership_practice_family_a, @membership_practice_family_b);

SELECT COUNT(*) AS remaining_practice_users
FROM users
WHERE id IN (@membership_practice_owner_id, @membership_practice_editor_id, @membership_practice_owner_b_id);

SELECT COUNT(*) AS remaining_practice_memberships
FROM family_memberships
WHERE family_id IN (@membership_practice_family_a, @membership_practice_family_b)
  AND user_id IN (@membership_practice_owner_id, @membership_practice_editor_id, @membership_practice_owner_b_id);

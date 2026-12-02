-- Executar uma vez, depois de 001 e 003. CREATE VIEW faz commit implicito.
-- Sem CREATE OR REPLACE: se existir, inspecionar antes de alterar.
USE afterlife_dev;
CREATE SQL SECURITY INVOKER VIEW active_family_owners AS
SELECT fm.family_id, fm.user_id
FROM family_memberships AS fm
INNER JOIN users AS u ON u.id = fm.user_id
WHERE fm.role = 'owner'
  AND fm.revoked_at IS NULL
  AND u.deactivated_at IS NULL;
-- A vista nao autoriza o acesso nem obriga cada familia a ter um owner.
-- SQL SECURITY INVOKER usa os privilegios de quem consulta a vista.
SHOW CREATE VIEW active_family_owners;

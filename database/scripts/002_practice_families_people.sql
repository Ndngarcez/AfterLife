-- Exercicio repetivel: dados inteiramente ficticios, anulados no fim.
-- Executar o ficheiro completo na mesma ligacao, depois do script 001.
USE afterlife_dev;
SET SESSION time_zone = '+00:00';
SET SESSION sql_mode = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';
SET NAMES utf8mb4 COLLATE utf8mb4_0900_ai_ci;

START TRANSACTION;

INSERT INTO families (name, description)
VALUES ('Familia Exemplo - exercicio SQL', 'Dados ficticios para aprendizagem.');

-- Guardar o id atribuido pelo MySQL; nao assumir que sera 1.
SET @practice_family_id = LAST_INSERT_ID();

INSERT INTO people (family_id, full_name, birth_date, life_status)
VALUES (@practice_family_id, 'Clara Exemplo', '1985-04-12', 'living');

-- Uma data aproximada fica na nota. Nao inventamos dia ou mes.
INSERT INTO people (family_id, full_name, birth_date_note, death_date_note, life_status)
VALUES (@practice_family_id, 'Manuel Exemplo', 'Cerca de 1940', 'Cerca de 2010', 'deceased');

-- JOIN junta cada pessoa a sua familia atraves das chaves relacionadas.
SELECT
    f.name AS family_name,
    p.full_name,
    p.birth_date,
    p.birth_date_note,
    p.life_status
FROM families AS f
INNER JOIN people AS p ON p.family_id = f.id
WHERE f.id = @practice_family_id
ORDER BY p.id;

-- Conta apenas as pessoas criadas neste exercicio: resultado esperado 2.
SELECT COUNT(*) AS practice_people_count
FROM people
WHERE family_id = @practice_family_id;

-- Desfaz os INSERTs. Nao desfaz CREATE TABLE nem recupera numeros AUTO_INCREMENT.
ROLLBACK;

-- Ambos devem devolver 0: os dados do exercicio nao ficaram guardados.
SELECT COUNT(*) AS remaining_practice_families FROM families WHERE id = @practice_family_id;
SELECT COUNT(*) AS remaining_practice_people FROM people WHERE family_id = @practice_family_id;

-- AfterLife: primeira etapa do esquema para MySQL 8.0.46.
-- Executar UMA VEZ. Se alguma tabela ja existir, parar e verificar o seu esquema.
-- CREATE TABLE faz commit implicito; este ficheiro nao e uma transacao unica.
USE afterlife_dev;

-- Configuracao desta ligacao, sem alterar a configuracao global do servidor.
SET SESSION time_zone = '+00:00';
SET SESSION sql_mode = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';
SET NAMES utf8mb4 COLLATE utf8mb4_0900_ai_ci;

-- Uma linha por familia. O nome pode repetir-se; o id e que identifica a linha.
CREATE TABLE families (
    id BIGINT NOT NULL AUTO_INCREMENT,
    name VARCHAR(200) NOT NULL,
    description TEXT NULL,
    created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),

    CONSTRAINT pk_families PRIMARY KEY (id),
    CONSTRAINT chk_families_name_not_blank
        CHECK (CHAR_LENGTH(TRIM(name)) > 0)
) ENGINE = InnoDB
  DEFAULT CHARACTER SET = utf8mb4
  COLLATE = utf8mb4_0900_ai_ci;

-- Uma pessoa pertence a uma familia; uma familia pode conter varias pessoas.
CREATE TABLE people (
    id BIGINT NOT NULL AUTO_INCREMENT,
    family_id BIGINT NOT NULL,
    full_name VARCHAR(200) NOT NULL,
    birth_date DATE NULL,
    birth_date_note VARCHAR(255) NULL,
    death_date DATE NULL,
    death_date_note VARCHAR(255) NULL,
    life_status VARCHAR(16) COLLATE utf8mb4_0900_bin NOT NULL DEFAULT 'unknown',
    birth_place VARCHAR(255) NULL,
    occupation VARCHAR(200) NULL,
    biography TEXT NULL,
    created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    updated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6)
        ON UPDATE CURRENT_TIMESTAMP(6),

    CONSTRAINT pk_people PRIMARY KEY (id),

    -- Prepara futuras FKs compostas que verificam tambem a familia do perfil.
    CONSTRAINT uq_people_family_id_id UNIQUE (family_id, id),

    CONSTRAINT fk_people_family
        FOREIGN KEY (family_id) REFERENCES families (id)
        ON DELETE RESTRICT
        ON UPDATE RESTRICT,

    CONSTRAINT chk_people_name_not_blank
        CHECK (CHAR_LENGTH(TRIM(full_name)) > 0),
    CONSTRAINT chk_people_life_status
        CHECK (life_status IN ('living', 'deceased', 'unknown')),
    CONSTRAINT chk_people_birth_death_order
        CHECK (birth_date IS NULL OR death_date IS NULL OR death_date >= birth_date),
    -- Uma data ou nota de falecimento pressupoe que a pessoa faleceu.
    CONSTRAINT chk_people_death_status
        CHECK ((death_date IS NULL AND death_date_note IS NULL) OR life_status = 'deceased')
) ENGINE = InnoDB
  DEFAULT CHARACTER SET = utf8mb4
  COLLATE = utf8mb4_0900_ai_ci;

-- Confirmar o que o servidor criou, incluindo PKs, FK e CHECKs.
SHOW CREATE TABLE families;
SHOW CREATE TABLE people;

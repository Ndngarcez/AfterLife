-- AfterLife: contas e associacoes a familias para MySQL 8.0.46.
-- Executar UMA VEZ, depois do script 001.
-- Se alguma tabela ja existir, parar e verificar o seu esquema.
-- CREATE TABLE faz commit implicito; este ficheiro nao e uma transacao unica.
-- Estas tabelas ainda nao implementam login, autorizacao ou a regra do ultimo owner.
USE afterlife_dev;

-- Configuracao desta ligacao, sem alterar a configuracao global do servidor.
SET SESSION time_zone = '+00:00';
SET SESSION sql_mode = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';
SET NAMES utf8mb4 COLLATE utf8mb4_0900_ai_ci;

CREATE TABLE users (
    id BIGINT NOT NULL AUTO_INCREMENT,
    display_name VARCHAR(200) NOT NULL,
    email VARCHAR(254) COLLATE utf8mb4_0900_bin NOT NULL,

    -- Politica inicial: minusculas e remocao de espacos comuns nas extremidades.
    -- Preserva pontos, sinal + e acentos. Nao valida sintaxe nem posse do email.
    -- O MySQL calcula este campo; omiti-lo nos INSERTs e UPDATEs.
    normalized_email VARCHAR(254) COLLATE utf8mb4_0900_bin
        GENERATED ALWAYS AS (LOWER(TRIM(email))) STORED NOT NULL,

    -- NULL significa que ainda nao existe uma credencial configurada.
    -- Um valor nao vazio nao prova que seja um hash seguro: a futura autenticacao
    -- tera de o produzir e validar. Nunca guardar palavras-passe em texto simples.
    password_hash VARCHAR(512) COLLATE utf8mb4_0900_bin NULL,
    created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    deactivated_at DATETIME(6) NULL,

    CONSTRAINT pk_users PRIMARY KEY (id),
    CONSTRAINT uq_users_normalized_email UNIQUE (normalized_email),
    CONSTRAINT chk_users_display_name_not_blank
        CHECK (CHAR_LENGTH(TRIM(display_name)) > 0),
    CONSTRAINT chk_users_email_not_blank
        CHECK (CHAR_LENGTH(TRIM(email)) > 0),
    CONSTRAINT chk_users_password_hash_not_blank
        CHECK (password_hash IS NULL OR CHAR_LENGTH(TRIM(password_hash)) > 0),
    CONSTRAINT chk_users_deactivation_order
        CHECK (deactivated_at IS NULL OR deactivated_at >= created_at)
) ENGINE = InnoDB
  DEFAULT CHARACTER SET = utf8mb4
  COLLATE = utf8mb4_0900_ai_ci;

-- A chave composta permite varias familias por conta e varias contas por familia,
-- mas impede repetir a mesma associacao. Uma conta tem um papel por familia.
CREATE TABLE family_memberships (
    family_id BIGINT NOT NULL,
    user_id BIGINT NOT NULL,
    role VARCHAR(16) COLLATE utf8mb4_0900_bin NOT NULL DEFAULT 'viewer',
    joined_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    revoked_at DATETIME(6) NULL,

    CONSTRAINT pk_family_memberships PRIMARY KEY (family_id, user_id),
    INDEX idx_family_memberships_user_family (user_id, family_id),
    CONSTRAINT fk_family_memberships_family
        FOREIGN KEY (family_id) REFERENCES families (id)
        ON DELETE RESTRICT
        ON UPDATE RESTRICT,
    CONSTRAINT fk_family_memberships_user
        FOREIGN KEY (user_id) REFERENCES users (id)
        ON DELETE RESTRICT
        ON UPDATE RESTRICT,
    CONSTRAINT chk_family_memberships_role
        CHECK (role IN ('owner', 'editor', 'viewer')),
    CONSTRAINT chk_family_memberships_revocation_order
        CHECK (revoked_at IS NULL OR revoked_at >= joined_at)
) ENGINE = InnoDB
  DEFAULT CHARACTER SET = utf8mb4
  COLLATE = utf8mb4_0900_ai_ci;

-- Confirmar a coluna gerada, a unicidade, as FKs e os CHECKs.
SHOW CREATE TABLE users;
SHOW CREATE TABLE family_memberships;

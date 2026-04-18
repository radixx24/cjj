from tortoise import BaseDBAsyncClient


async def upgrade(db: BaseDBAsyncClient) -> str:
    return """
        CREATE TABLE IF NOT EXISTS "courts" (
    "id" SERIAL NOT NULL PRIMARY KEY,
    "nombre_local" VARCHAR(150) NOT NULL UNIQUE,
    "nombre_oficial" VARCHAR(255) NOT NULL,
    "clave_juzgado" VARCHAR(50) NOT NULL UNIQUE,
    "secretario" VARCHAR(255),
    "puesto" VARCHAR(255),
    "direccion" TEXT,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
COMMENT ON TABLE "courts" IS 'Juzgado resuelto desde el catálogo oficial del CJJ.';
CREATE TABLE IF NOT EXISTS "monitoring_state" (
    "id" SERIAL NOT NULL PRIMARY KEY,
    "consecutive_business_days_without_updates" INT NOT NULL DEFAULT 0,
    "last_check_date" DATE,
    "last_update_date" DATE,
    "warning_sent_today" BOOL NOT NULL DEFAULT False,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
COMMENT ON TABLE "monitoring_state" IS 'Estado acumulado del monitoreo del sistema.';
CREATE TABLE IF NOT EXISTS "scrape_executions" (
    "id" SERIAL NOT NULL PRIMARY KEY,
    "started_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "finished_at" TIMESTAMPTZ,
    "had_updates" BOOL NOT NULL DEFAULT False,
    "mail_sent" BOOL NOT NULL DEFAULT False,
    "total_courts" INT NOT NULL DEFAULT 0,
    "total_cases" INT NOT NULL DEFAULT 0,
    "total_records_seen" INT NOT NULL DEFAULT 0,
    "total_new_records" INT NOT NULL DEFAULT 0,
    "error_message" TEXT
);
COMMENT ON TABLE "scrape_executions" IS 'Registro de cada corrida del scraper.';
CREATE TABLE IF NOT EXISTS "watched_cases" (
    "id" SERIAL NOT NULL PRIMARY KEY,
    "expediente" VARCHAR(100) NOT NULL,
    "activo" BOOL NOT NULL DEFAULT True,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "court_id" INT NOT NULL REFERENCES "courts" ("id") ON DELETE CASCADE,
    CONSTRAINT "uid_watched_cas_court_i_e64133" UNIQUE ("court_id", "expediente")
);
COMMENT ON TABLE "watched_cases" IS 'Expediente monitoreado por el sistema.';
CREATE TABLE IF NOT EXISTS "bulletin_records" (
    "id" SERIAL NOT NULL PRIMARY KEY,
    "fingerprint" VARCHAR(64) NOT NULL UNIQUE,
    "expediente" VARCHAR(100) NOT NULL,
    "clave_juzgado" VARCHAR(50) NOT NULL,
    "fecha_promocion" TIMESTAMPTZ,
    "fecha_acuerdo" TIMESTAMPTZ,
    "fecha_resolucion" TIMESTAMPTZ,
    "boletin_principal" TEXT,
    "boletin_secundario" TEXT,
    "numero_boletin" INT,
    "tipo" VARCHAR(100),
    "notificacion" VARCHAR(100),
    "di" VARCHAR(20),
    "descripcion" VARCHAR(255),
    "autores" TEXT,
    "demandados" TEXT,
    "promoventes" TEXT,
    "actores" TEXT,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "scrape_execution_id" INT REFERENCES "scrape_executions" ("id") ON DELETE SET NULL,
    "watched_case_id" INT NOT NULL REFERENCES "watched_cases" ("id") ON DELETE CASCADE
);
COMMENT ON TABLE "bulletin_records" IS 'Movimiento o extracto individual obtenido desde el endpoint forean_expedient.';
CREATE TABLE IF NOT EXISTS "aerich" (
    "id" SERIAL NOT NULL PRIMARY KEY,
    "version" VARCHAR(255) NOT NULL,
    "app" VARCHAR(100) NOT NULL,
    "content" JSONB NOT NULL
);"""


async def downgrade(db: BaseDBAsyncClient) -> str:
    return """
        """

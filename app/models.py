"""
Modelos ORM de Tortoise para persistir juzgados, expedientes y ejecuciones.

Interactúa con:
- app.repository para guardar y consultar registros.
- Aerich para generar migraciones.
"""

from tortoise import fields
from tortoise.models import Model


class Court(Model):
    """
    Juzgado resuelto desde el catálogo oficial del CJJ.

    Interactúa con:
    - nombre_local de la configuración.
    - nombre_oficial del catálogo/configuración.
    - clave_juzgado que devuelve la API.
    """
    id = fields.IntField(pk=True)
    nombre_local = fields.CharField(max_length=150, unique=True)
    nombre_oficial = fields.CharField(max_length=255)
    clave_juzgado = fields.CharField(max_length=50, unique=True)
    secretario = fields.CharField(max_length=255, null=True)
    puesto = fields.CharField(max_length=255, null=True)
    direccion = fields.TextField(null=True)

    created_at = fields.DatetimeField(auto_now_add=True)
    updated_at = fields.DatetimeField(auto_now=True)

    class Meta:
        table = "courts"

    def __str__(self):
        return f"{self.nombre_oficial} ({self.clave_juzgado})"


class WatchedCase(Model):
    """
    Expediente monitoreado por el sistema.

    Interactúa con:
    - Court mediante relación FK.
    - expediente configurado en JUZGADOS_Y_EXPEDIENTES.
    """
    id = fields.IntField(pk=True)
    court = fields.ForeignKeyField(
        "models.Court",
        related_name="cases",
        on_delete=fields.CASCADE
    )
    expediente = fields.CharField(max_length=100)
    activo = fields.BooleanField(default=True)

    created_at = fields.DatetimeField(auto_now_add=True)
    updated_at = fields.DatetimeField(auto_now=True)

    class Meta:
        table = "watched_cases"
        unique_together = (("court", "expediente"),)

    def __str__(self):
        return f"{self.expediente} - {self.court_id}"


class ScrapeExecution(Model):
    """
    Registro de cada corrida del scraper.

    Interactúa con:
    - app.main para marcar inicio y fin de ejecución.
    - mailer para indicar si se envió correo.
    """
    id = fields.IntField(pk=True)
    started_at = fields.DatetimeField(auto_now_add=True)
    finished_at = fields.DatetimeField(null=True)

    had_updates = fields.BooleanField(default=False)
    mail_sent = fields.BooleanField(default=False)

    total_courts = fields.IntField(default=0)
    total_cases = fields.IntField(default=0)
    total_records_seen = fields.IntField(default=0)
    total_new_records = fields.IntField(default=0)

    error_message = fields.TextField(null=True)

    class Meta:
        table = "scrape_executions"


class BulletinRecord(Model):
    """
    Movimiento o extracto individual obtenido desde el endpoint forean_expedient.

    Interactúa con:
    - WatchedCase mediante FK.
    - ScrapeExecution mediante FK para saber en qué corrida entró.
    - normalizers.construir_fingerprint_registro para evitar duplicados.
    """
    id = fields.IntField(pk=True)
    watched_case = fields.ForeignKeyField(
        "models.WatchedCase",
        related_name="records",
        on_delete=fields.CASCADE
    )
    scrape_execution = fields.ForeignKeyField(
        "models.ScrapeExecution",
        related_name="new_records",
        on_delete=fields.SET_NULL,
        null=True
    )

    fingerprint = fields.CharField(max_length=64, unique=True)

    expediente = fields.CharField(max_length=100)
    clave_juzgado = fields.CharField(max_length=50)

    fecha_promocion = fields.DatetimeField(null=True)
    fecha_acuerdo = fields.DatetimeField(null=True)
    fecha_resolucion = fields.DatetimeField(null=True)

    boletin_principal = fields.TextField(null=True)
    boletin_secundario = fields.TextField(null=True)
    numero_boletin = fields.IntField(null=True)

    tipo = fields.CharField(max_length=100, null=True)
    notificacion = fields.CharField(max_length=100, null=True)
    di = fields.CharField(max_length=20, null=True)
    descripcion = fields.CharField(max_length=255, null=True)

    autores = fields.TextField(null=True)
    demandados = fields.TextField(null=True)
    promoventes = fields.TextField(null=True)
    actores = fields.TextField(null=True)

    created_at = fields.DatetimeField(auto_now_add=True)

    class Meta:
        table = "bulletin_records"

    def __str__(self):
        return f"{self.expediente} - {self.clave_juzgado}"


class MonitoringState(Model):
    """
    Estado acumulado del monitoreo del sistema.

    Interactúa con:
    - app.main para incrementar o reiniciar la racha de días hábiles sin novedades.
    - app.mailer para decidir si se manda advertencia.
    """
    id = fields.IntField(pk=True)

    consecutive_business_days_without_updates = fields.IntField(default=0)

    last_check_date = fields.DateField(null=True)
    last_update_date = fields.DateField(null=True)

    warning_sent_today = fields.BooleanField(default=False)

    created_at = fields.DatetimeField(auto_now_add=True)
    updated_at = fields.DatetimeField(auto_now=True)

    class Meta:
        table = "monitoring_state"
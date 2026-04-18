"""
Capa de persistencia y operaciones de base de datos.

Interactúa con:
- app.models para crear y consultar registros.
- app.normalizers para generar fingerprint.
"""

from datetime import datetime, timezone

from app.models import Court
from app.models import WatchedCase
from app.models import ScrapeExecution
from app.models import BulletinRecord
from app.models import MonitoringState
from app.normalizers import construir_fingerprint_registro


async def get_or_create_court(nombre_local, nombre_oficial, datos_juzgado):
    """
    Crea o actualiza un juzgado en base de datos.

    Interactúa con:
    - Court.nombre_local
    - Court.clave_juzgado
    - datos del catálogo del juzgado
    """
    court, created = await Court.get_or_create(
        nombre_local=nombre_local,
        defaults={
            "nombre_oficial": nombre_oficial,
            "clave_juzgado": datos_juzgado.get("clave"),
            "secretario": datos_juzgado.get("secretario"),
            "puesto": datos_juzgado.get("puesto"),
            "direccion": datos_juzgado.get("direccion"),
        }
    )

    court.nombre_oficial = nombre_oficial
    court.clave_juzgado = datos_juzgado.get("clave")
    court.secretario = datos_juzgado.get("secretario")
    court.puesto = datos_juzgado.get("puesto")
    court.direccion = datos_juzgado.get("direccion")
    await court.save()

    return court


async def get_or_create_watched_case(court, expediente):
    """
    Crea o actualiza un expediente monitoreado.

    Interactúa con:
    - WatchedCase.court
    - WatchedCase.expediente
    """
    watched_case, created = await WatchedCase.get_or_create(
        court=court,
        expediente=expediente,
        defaults={
            "activo": True
        }
    )

    watched_case.activo = True
    await watched_case.save()

    return watched_case


async def create_scrape_execution():
    """
    Crea un registro de nueva corrida del scraper.

    Interactúa con:
    - modelo ScrapeExecution.
    """
    execution = await ScrapeExecution.create()
    return execution


async def finish_scrape_execution(
    execution,
    had_updates,
    mail_sent,
    total_courts,
    total_cases,
    total_records_seen,
    total_new_records,
    error_message=None
):
    """
    Finaliza el registro de la corrida.

    Interactúa con:
    - campos de ScrapeExecution para resumen final.
    """
    execution.finished_at = datetime.now(timezone.utc)
    execution.had_updates = had_updates
    execution.mail_sent = mail_sent
    execution.total_courts = total_courts
    execution.total_cases = total_cases
    execution.total_records_seen = total_records_seen
    execution.total_new_records = total_new_records
    execution.error_message = error_message
    await execution.save()


async def guardar_registro_si_no_existe(watched_case, execution, registro):
    """
    Guarda un registro sólo si no existe ya en base de datos.

    Interactúa con:
    - BulletinRecord.fingerprint
    - campos del registro normalizado.
    """
    fingerprint = construir_fingerprint_registro(registro)

    existente = await BulletinRecord.filter(fingerprint=fingerprint).first()

    if existente is not None:
        return False, existente

    nuevo = await BulletinRecord.create(
        watched_case=watched_case,
        scrape_execution=execution,
        fingerprint=fingerprint,
        expediente=registro.get("expediente"),
        clave_juzgado=registro.get("clave_juzgado"),
        fecha_promocion=registro.get("fecha_promocion"),
        fecha_acuerdo=registro.get("fecha_acuerdo"),
        fecha_resolucion=registro.get("fecha_resolucion"),
        boletin_principal=registro.get("boletin_principal"),
        boletin_secundario=registro.get("boletin_secundario"),
        numero_boletin=registro.get("numero_boletin"),
        tipo=registro.get("tipo"),
        notificacion=registro.get("notificacion"),
        di=registro.get("di"),
        descripcion=registro.get("descripcion"),
        autores=registro.get("autores"),
        demandados=registro.get("demandados"),
        promoventes=registro.get("promoventes"),
        actores=registro.get("actores"),
    )

    return True, nuevo


async def get_monitoring_state():
    """
    Obtiene el estado global del monitoreo. Si no existe, lo crea.

    Interactúa con:
    - MonitoringState.
    """
    state = await MonitoringState.first()

    if state is None:
        state = await MonitoringState.create()

    return state


async def guardar_estado_monitoreo(
    state,
    consecutive_business_days_without_updates,
    last_check_date,
    last_update_date,
    warning_sent_today
):
    """
    Actualiza el estado global del monitoreo.

    Interactúa con:
    - campos de MonitoringState.
    """
    state.consecutive_business_days_without_updates = consecutive_business_days_without_updates
    state.last_check_date = last_check_date
    state.last_update_date = last_update_date
    state.warning_sent_today = warning_sent_today
    await state.save()
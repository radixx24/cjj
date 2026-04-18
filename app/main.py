"""
Punto de entrada principal del proceso.

Interactúa con:
- app.db para inicializar y cerrar la base de datos.
- app.scraper para obtener información remota.
- app.repository para persistencia y control de duplicados.
- app.mailer para enviar aviso por correo si hay cambios.
- app.business_days para contar rachas de días hábiles sin novedades.
"""

import asyncio
import json
from datetime import datetime, timezone

from tortoise.transactions import in_transaction

from app.db import init_db
from app.db import close_db
from app.scraper import ejecutar_scraper
from app.repository import create_scrape_execution
from app.repository import finish_scrape_execution
from app.repository import get_or_create_court
from app.repository import get_or_create_watched_case
from app.repository import guardar_registro_si_no_existe
from app.repository import get_monitoring_state
from app.repository import guardar_estado_monitoreo
from app.mailer import enviar_correo_si_hay_actualizacion
from app.mailer import enviar_correo_advertencia_sin_novedades
from app.business_days import es_dia_habil
from app.business_days import contar_dias_habiles_entre


async def procesar_scraper():
    """
    Ejecuta la consulta del scraper, guarda resultados en Tortoise,
    evita duplicados, manda correo si hubo actualización y advierte
    si pasan 2 días hábiles seguidos sin novedades.

    Interactúa con:
    - todos los bloques del scraper.
    - los modelos Court, WatchedCase, BulletinRecord, ScrapeExecution y MonitoringState.
    """
    await init_db()

    execution = await create_scrape_execution()

    had_updates = False
    mail_sent = False
    warning_mail_sent = False
    total_courts = 0
    total_cases = 0
    total_records_seen = 0
    total_new_records = 0
    new_records = []

    hoy = datetime.now(timezone.utc).date()

    try:
        datos = ejecutar_scraper()

        for bloque_juzgado in datos:
            clave_juzgado = bloque_juzgado.get("clave_juzgado")
            error = bloque_juzgado.get("error")

            if error is not None:
                continue

            total_courts = total_courts + 1

            court = await get_or_create_court(
                nombre_local=bloque_juzgado.get("juzgado_local"),
                nombre_oficial=bloque_juzgado.get("nombre_oficial"),
                datos_juzgado=bloque_juzgado.get("catalogo_juzgado", {})
            )

            consultas = bloque_juzgado.get("consultas", [])

            for consulta in consultas:
                total_cases = total_cases + 1

                expediente_buscado = consulta.get("expediente_buscado")
                watched_case = await get_or_create_watched_case(court, expediente_buscado)

                resultados = consulta.get("resultados", [])

                for registro in resultados:
                    total_records_seen = total_records_seen + 1

                    async with in_transaction():
                        creado, record = await guardar_registro_si_no_existe(
                            watched_case=watched_case,
                            execution=execution,
                            registro=registro
                        )

                    if creado is True:
                        had_updates = True
                        total_new_records = total_new_records + 1

                        new_records.append({
                            "expediente": registro.get("expediente"),
                            "clave_juzgado": clave_juzgado,
                            "fecha_promocion": str(registro.get("fecha_promocion")),
                            "fecha_acuerdo": str(registro.get("fecha_acuerdo")),
                            "tipo": registro.get("tipo"),
                            "descripcion": registro.get("descripcion"),
                            "boletin_principal": registro.get("boletin_principal"),
                        })

        resumen = {
            "had_updates": had_updates,
            "total_courts": total_courts,
            "total_cases": total_cases,
            "total_records_seen": total_records_seen,
            "total_new_records": total_new_records,
            "new_records": new_records,
            "warning_mail_sent": False,
            "consecutive_business_days_without_updates": 0,
        }

        if had_updates is True:
            mail_sent = await enviar_correo_si_hay_actualizacion(resumen)

        state = await get_monitoring_state()

        nueva_racha = state.consecutive_business_days_without_updates
        nueva_last_update_date = state.last_update_date
        nuevo_warning_sent_today = False

        if es_dia_habil(hoy) is True:
            if had_updates is True:
                nueva_racha = 0
                nueva_last_update_date = hoy
                nuevo_warning_sent_today = False
            else:
                dias_habiles_transcurridos = contar_dias_habiles_entre(
                    state.last_check_date,
                    hoy
                )

                if state.last_check_date == hoy:
                    nueva_racha = state.consecutive_business_days_without_updates
                    nuevo_warning_sent_today = state.warning_sent_today
                else:
                    if dias_habiles_transcurridos <= 0:
                        dias_habiles_transcurridos = 1

                    nueva_racha = (
                        state.consecutive_business_days_without_updates +
                        dias_habiles_transcurridos
                    )
                    nuevo_warning_sent_today = False

                if nueva_racha == 2 and nuevo_warning_sent_today is False:
                    warning_mail_sent = await enviar_correo_advertencia_sin_novedades(
                        resumen=resumen,
                        dias_sin_novedad=nueva_racha
                    )
                    nuevo_warning_sent_today = warning_mail_sent

        await guardar_estado_monitoreo(
            state=state,
            consecutive_business_days_without_updates=nueva_racha,
            last_check_date=hoy,
            last_update_date=nueva_last_update_date,
            warning_sent_today=nuevo_warning_sent_today
        )

        resumen["warning_mail_sent"] = warning_mail_sent
        resumen["consecutive_business_days_without_updates"] = nueva_racha

        await finish_scrape_execution(
            execution=execution,
            had_updates=had_updates,
            mail_sent=mail_sent or warning_mail_sent,
            total_courts=total_courts,
            total_cases=total_cases,
            total_records_seen=total_records_seen,
            total_new_records=total_new_records,
            error_message=None
        )

        print(json.dumps(resumen, ensure_ascii=False, indent=4))

    except Exception as error:
        await finish_scrape_execution(
            execution=execution,
            had_updates=had_updates,
            mail_sent=mail_sent or warning_mail_sent,
            total_courts=total_courts,
            total_cases=total_cases,
            total_records_seen=total_records_seen,
            total_new_records=total_new_records,
            error_message=str(error)
        )
        raise
    finally:
        await close_db()


if __name__ == "__main__":
    asyncio.run(procesar_scraper())
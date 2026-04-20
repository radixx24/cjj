"""
Envío de correo cuando se detectan actualizaciones o cuando se
acumulan días hábiles sin notificación de acuerdo.

Interactúa con:
- variables SMTP definidas en app.config.
- resumen de nuevos registros generado por app.main.
- HTML del correo construido dentro de este archivo.
"""

from email.message import EmailMessage
import html
import aiosmtplib

from app.config import MAIL_ENABLED
from app.config import SMTP_HOST
from app.config import SMTP_PORT
from app.config import SMTP_USERNAME
from app.config import SMTP_PASSWORD
from app.config import SMTP_FROM
from app.config import SMTP_TO_LIST


def escapar_html(valor):
    """
    Escapa texto para insertarlo de forma segura en HTML.

    Interactúa con:
    - valores de texto provenientes del resumen del scraper.
    """
    if valor is None:
        return ""

    return html.escape(str(valor))


def construir_cuerpo_correo_actualizacion_texto(resumen):
    """
    Construye el contenido en texto plano del correo de actualización.

    Interactúa con:
    - el diccionario 'resumen' producido en app.main.
    """
    lineas = []

    lineas.append("Se detectaron actualizaciones en expedientes monitoreados.")
    lineas.append("")
    lineas.append(f"Juzgados consultados: {resumen.get('total_courts')}")
    lineas.append(f"Expedientes consultados: {resumen.get('total_cases')}")
    lineas.append(f"Registros nuevos: {resumen.get('total_new_records')}")
    lineas.append("")
    lineas.append("Detalle de nuevos movimientos:")
    lineas.append("")

    nuevos_registros = resumen.get("new_records", [])

    for item in nuevos_registros:
        nombre_juzgado = item.get("nombre_juzgado") or item.get("clave_juzgado")
        lineas.append(f"- Juzgado: {nombre_juzgado}")
        lineas.append(f"  Expediente: {item.get('expediente')}")
        lineas.append(f"  Fecha promoción: {item.get('fecha_promocion')}")
        lineas.append(f"  Fecha acuerdo: {item.get('fecha_acuerdo')}")
        lineas.append(f"  Tipo: {item.get('tipo')}")
        lineas.append(f"  Notificación: {item.get('notificacion')}")
        lineas.append(f"  Descripción: {item.get('descripcion')}")
        lineas.append(f"  Boletín: {item.get('boletin_principal')}")
        lineas.append("")

    return "\n".join(lineas)


def construir_items_html_actualizacion(resumen, max_items_visibles=40):
    """
    Construye las tarjetas HTML de movimientos nuevos.

    Interactúa con:
    - clase CSS .record-card en el HTML del correo.
    - clase CSS .record-grid en el HTML del correo.
    - clase CSS .record-label en el HTML del correo.
    - clase CSS .record-value en el HTML del correo.
    """
    nuevos_registros = resumen.get("new_records", [])
    html_items = []
    contador = 0

    for item in nuevos_registros:
        contador = contador + 1

        if contador > max_items_visibles:
            break

        expediente = escapar_html(item.get("expediente"))
        nombre_juzgado = escapar_html(item.get("nombre_juzgado") or item.get("clave_juzgado"))
        fecha_promocion = escapar_html(item.get("fecha_promocion"))
        fecha_acuerdo = escapar_html(item.get("fecha_acuerdo"))
        tipo = escapar_html(item.get("tipo"))
        notificacion = escapar_html(item.get("notificacion"))
        descripcion = escapar_html(item.get("descripcion"))
        boletin_principal = escapar_html(item.get("boletin_principal"))

        bloque = f"""
        <div class="record-card">
            <div class="record-title">Expediente {expediente}</div>

            <div class="record-grid">
                <div>
                    <div class="record-label">Juzgado</div>
                    <div class="record-value">{nombre_juzgado}</div>
                </div>

                <div>
                    <div class="record-label">Tipo</div>
                    <div class="record-value">{tipo}</div>
                </div>

                <div>
                    <div class="record-label">Fecha de promoción</div>
                    <div class="record-value">{fecha_promocion}</div>
                </div>

                <div>
                    <div class="record-label">Fecha de acuerdo</div>
                    <div class="record-value">{fecha_acuerdo}</div>
                </div>
            </div>

            <div class="record-section">
                <div class="record-label">Notificación</div>
                <div class="record-value">{notificacion}</div>
            </div>

            <div class="record-section">
                <div class="record-label">Descripción</div>
                <div class="record-value">{descripcion}</div>
            </div>

            <div class="record-section">
                <div class="record-label">Boletín</div>
                <div class="record-value">{boletin_principal}</div>
            </div>
        </div>
        """
        html_items.append(bloque)

    faltantes = len(nuevos_registros) - max_items_visibles

    if faltantes > 0:
        html_items.append(
            f"""
            <div class="more-box">
                Se muestran los primeros {max_items_visibles} registros.
                Hay {faltantes} registro(s) adicional(es) en esta corrida.
            </div>
            """
        )

    return "\n".join(html_items)


def construir_cuerpo_correo_actualizacion_html(resumen):
    """
    Construye el contenido HTML del correo de actualización.

    Interactúa con:
    - HTML raíz del correo.
    - clases CSS:
      .email-shell
      .email-card
      .header
      .badge
      .summary-grid
      .summary-item
      .section-title
      .record-card
      .record-title
      .record-grid
      .record-label
      .record-value
      .record-section
      .more-box
      .footer
    """
    total_courts = escapar_html(resumen.get("total_courts"))
    total_cases = escapar_html(resumen.get("total_cases"))
    total_new_records = escapar_html(resumen.get("total_new_records"))

    items_html = construir_items_html_actualizacion(resumen, max_items_visibles=460)

    html_correo = f"""
    <!DOCTYPE html>
    <html lang="es">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Actualización de expedientes</title>
        <style>
            body {{
                margin: 0;
                padding: 0;
                background-color: #f4f6f8;
                font-family: Arial, Helvetica, sans-serif;
                color: #1f2937;
            }}

            .email-shell {{
                width: 100%;
                padding: 24px 12px;
                box-sizing: border-box;
            }}

            .email-card {{
                max-width: 900px;
                margin: 0 auto;
                background-color: #ffffff;
                border: 1px solid #e5e7eb;
                border-radius: 14px;
                overflow: hidden;
                box-shadow: 0 4px 18px rgba(0, 0, 0, 0.06);
            }}

            .header {{
                background: linear-gradient(135deg, #0f172a, #1d4ed8);
                color: #ffffff;
                padding: 28px 24px;
            }}

            .header h1 {{
                margin: 0 0 8px 0;
                font-size: 24px;
                line-height: 1.3;
            }}

            .header p {{
                margin: 0;
                font-size: 14px;
                line-height: 1.6;
                opacity: 0.95;
            }}

            .badge {{
                display: inline-block;
                margin-top: 14px;
                padding: 8px 12px;
                border-radius: 999px;
                background-color: rgba(255, 255, 255, 0.15);
                font-size: 13px;
                font-weight: bold;
            }}

            .content {{
                padding: 24px;
            }}

            .summary-grid {{
                width: 100%;
                font-size: 0;
                margin-bottom: 24px;
            }}

            .summary-item {{
                display: inline-block;
                vertical-align: top;
                width: 33.3333%;
                box-sizing: border-box;
                padding: 8px;
            }}

            .summary-box {{
                background-color: #f8fafc;
                border: 1px solid #e5e7eb;
                border-radius: 12px;
                padding: 16px;
                min-height: 86px;
            }}

            .summary-label {{
                font-size: 12px;
                color: #6b7280;
                margin-bottom: 8px;
                text-transform: uppercase;
                letter-spacing: 0.04em;
            }}

            .summary-value {{
                font-size: 26px;
                font-weight: bold;
                color: #111827;
            }}

            .section-title {{
                font-size: 18px;
                font-weight: bold;
                margin: 8px 0 16px 0;
                color: #111827;
            }}

            .record-card {{
                border: 1px solid #e5e7eb;
                border-radius: 12px;
                padding: 18px;
                margin-bottom: 16px;
                background-color: #ffffff;
            }}

            .record-title {{
                font-size: 17px;
                font-weight: bold;
                margin-bottom: 14px;
                color: #0f172a;
            }}

            .record-grid {{
                width: 100%;
                font-size: 0;
                margin-bottom: 12px;
            }}

            .record-grid > div {{
                display: inline-block;
                vertical-align: top;
                width: 50%;
                box-sizing: border-box;
                padding: 6px 8px 6px 0;
            }}

            .record-label {{
                font-size: 12px;
                color: #6b7280;
                margin-bottom: 4px;
                text-transform: uppercase;
                letter-spacing: 0.03em;
            }}

            .record-value {{
                font-size: 14px;
                color: #111827;
                line-height: 1.6;
                word-break: break-word;
                white-space: pre-wrap;
            }}

            .record-section {{
                margin-top: 12px;
            }}

            .more-box {{
                background-color: #eff6ff;
                border: 1px solid #bfdbfe;
                color: #1d4ed8;
                border-radius: 12px;
                padding: 16px;
                font-size: 14px;
                line-height: 1.6;
            }}

            .footer {{
                border-top: 1px solid #e5e7eb;
                background-color: #f9fafb;
                padding: 18px 24px;
                font-size: 12px;
                color: #6b7280;
                line-height: 1.6;
            }}

            @media only screen and (max-width: 700px) {{
                .summary-item {{
                    width: 100%;
                }}

                .record-grid > div {{
                    width: 100%;
                }}
            }}
        </style>
    </head>
    <body>
        <div class="email-shell">
            <div class="email-card">
                <div class="header">
                    <h1>Actualización de expedientes monitoreados</h1>
                    <p>Se detectaron movimientos nuevos en la última corrida del sistema.</p>
                    <div class="badge">{total_new_records} registro(s) nuevo(s)</div>
                </div>

                <div class="content">
                    <div class="summary-grid">
                        <div class="summary-item">
                            <div class="summary-box">
                                <div class="summary-label">Juzgados consultados</div>
                                <div class="summary-value">{total_courts}</div>
                            </div>
                        </div>

                        <div class="summary-item">
                            <div class="summary-box">
                                <div class="summary-label">Expedientes consultados</div>
                                <div class="summary-value">{total_cases}</div>
                            </div>
                        </div>

                        <div class="summary-item">
                            <div class="summary-box">
                                <div class="summary-label">Registros nuevos</div>
                                <div class="summary-value">{total_new_records}</div>
                            </div>
                        </div>
                    </div>

                    <div class="section-title">Detalle de movimientos</div>

                    {items_html}
                </div>

                <div class="footer">
                    Este correo fue generado automáticamente por gabo garrobo.
                </div>
            </div>
        </div>
    </body>
    </html>
    """
    return html_correo


def construir_cuerpo_correo_advertencia_texto(resumen, dias_sin_novedad):
    """
    Construye el cuerpo del correo de advertencia en texto plano.

    Interactúa con:
    - resumen generado en app.main.
    - contador de días hábiles sin actualización.
    """
    lineas = []

    lineas.append("Advertencia del monitor de expedientes.")
    lineas.append("")
    lineas.append(
        f"No se detectó ninguna notificación de acuerdo nueva durante "
        f"{dias_sin_novedad} días hábiles consecutivos."
    )
    lineas.append("")
    lineas.append(f"Juzgados consultados: {resumen.get('total_courts')}")
    lineas.append(f"Expedientes consultados: {resumen.get('total_cases')}")
    lineas.append(f"Registros observados en la corrida: {resumen.get('total_records_seen')}")
    lineas.append(f"Registros nuevos detectados: {resumen.get('total_new_records')}")
    lineas.append("")
    lineas.append(
        "Se recomienda revisar manualmente si el portal publicó acuerdos "
        "o si hubo un cambio en el formato de los datos."
    )

    return "\n".join(lineas)


def construir_cuerpo_correo_advertencia_html(resumen, dias_sin_novedad):
    """
    Construye el contenido HTML del correo de advertencia.

    Interactúa con:
    - HTML raíz del correo.
    - clases CSS:
      .email-shell
      .email-card
      .header-warning
      .warning-badge
      .summary-grid
      .summary-item
      .summary-box
      .summary-label
      .summary-value
      .alert-box
      .footer
    """
    total_courts = escapar_html(resumen.get("total_courts"))
    total_cases = escapar_html(resumen.get("total_cases"))
    total_records_seen = escapar_html(resumen.get("total_records_seen"))
    total_new_records = escapar_html(resumen.get("total_new_records"))
    dias = escapar_html(dias_sin_novedad)

    html_correo = f"""
    <!DOCTYPE html>
    <html lang="es">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Advertencia de monitoreo</title>
        <style>
            body {{
                margin: 0;
                padding: 0;
                background-color: #f4f6f8;
                font-family: Arial, Helvetica, sans-serif;
                color: #1f2937;
            }}

            .email-shell {{
                width: 100%;
                padding: 24px 12px;
                box-sizing: border-box;
            }}

            .email-card {{
                max-width: 900px;
                margin: 0 auto;
                background-color: #ffffff;
                border: 1px solid #e5e7eb;
                border-radius: 14px;
                overflow: hidden;
                box-shadow: 0 4px 18px rgba(0, 0, 0, 0.06);
            }}

            .header-warning {{
                background: linear-gradient(135deg, #7c2d12, #ea580c);
                color: #ffffff;
                padding: 28px 24px;
            }}

            .header-warning h1 {{
                margin: 0 0 8px 0;
                font-size: 24px;
                line-height: 1.3;
            }}

            .header-warning p {{
                margin: 0;
                font-size: 14px;
                line-height: 1.6;
                opacity: 0.95;
            }}

            .warning-badge {{
                display: inline-block;
                margin-top: 14px;
                padding: 8px 12px;
                border-radius: 999px;
                background-color: rgba(255, 255, 255, 0.16);
                font-size: 13px;
                font-weight: bold;
            }}

            .content {{
                padding: 24px;
            }}

            .alert-box {{
                background-color: #fff7ed;
                border: 1px solid #fdba74;
                color: #9a3412;
                border-radius: 12px;
                padding: 16px;
                font-size: 14px;
                line-height: 1.7;
                margin-bottom: 22px;
            }}

            .summary-grid {{
                width: 100%;
                font-size: 0;
            }}

            .summary-item {{
                display: inline-block;
                vertical-align: top;
                width: 50%;
                box-sizing: border-box;
                padding: 8px;
            }}

            .summary-box {{
                background-color: #f8fafc;
                border: 1px solid #e5e7eb;
                border-radius: 12px;
                padding: 16px;
                min-height: 86px;
            }}

            .summary-label {{
                font-size: 12px;
                color: #6b7280;
                margin-bottom: 8px;
                text-transform: uppercase;
                letter-spacing: 0.04em;
            }}

            .summary-value {{
                font-size: 24px;
                font-weight: bold;
                color: #111827;
            }}

            .footer {{
                border-top: 1px solid #e5e7eb;
                background-color: #f9fafb;
                padding: 18px 24px;
                font-size: 12px;
                color: #6b7280;
                line-height: 1.6;
            }}

            @media only screen and (max-width: 700px) {{
                .summary-item {{
                    width: 100%;
                }}
            }}
        </style>
    </head>
    <body>
        <div class="email-shell">
            <div class="email-card">
                <div class="header-warning">
                    <h1>Advertencia del monitor de expedientes</h1>
                    <p>No se detectó ninguna notificación de acuerdo dentro del umbral configurado.</p>
                    <div class="warning-badge">{dias} día(s) hábil(es) sin notificación de acuerdo</div>
                </div>

                <div class="content">
                    <div class="alert-box">
                        No se detectó ninguna notificación de acuerdo nueva durante
                        <strong>{dias}</strong> día(s) hábil(es) consecutivo(s).
                        Se recomienda revisar manualmente la fuente y validar si hubo cambios en la publicación de acuerdos.
                    </div>

                    <div class="summary-grid">
                        <div class="summary-item">
                            <div class="summary-box">
                                <div class="summary-label">Juzgados consultados</div>
                                <div class="summary-value">{total_courts}</div>
                            </div>
                        </div>

                        <div class="summary-item">
                            <div class="summary-box">
                                <div class="summary-label">Expedientes consultados</div>
                                <div class="summary-value">{total_cases}</div>
                            </div>
                        </div>

                        <div class="summary-item">
                            <div class="summary-box">
                                <div class="summary-label">Registros observados</div>
                                <div class="summary-value">{total_records_seen}</div>
                            </div>
                        </div>

                        <div class="summary-item">
                            <div class="summary-box">
                                <div class="summary-label">Registros nuevos detectados</div>
                                <div class="summary-value">{total_new_records}</div>
                            </div>
                        </div>
                    </div>
                </div>

                <div class="footer">
                    Este correo fue generado automáticamente por el monitor de expedientes.
                </div>
            </div>
        </div>
    </body>
    </html>
    """
    return html_correo


async def enviar_correo_si_hay_actualizacion(resumen):
    """
    Envía correo únicamente cuando hay registros nuevos.

    Interactúa con:
    - MAIL_ENABLED
    - SMTP_HOST, SMTP_PORT, SMTP_USERNAME, SMTP_PASSWORD
    - SMTP_FROM, SMTP_TO_LIST
    """
    print("========== INICIO ENVIO ACTUALIZACION ==========")
    print("MAIL_ENABLED:", MAIL_ENABLED)
    print("SMTP_HOST:", SMTP_HOST)
    print("SMTP_PORT:", SMTP_PORT)
    print("SMTP_USERNAME:", SMTP_USERNAME)
    print("SMTP_FROM:", SMTP_FROM)
    print("SMTP_TO_LIST:", SMTP_TO_LIST)

    total_new_records = resumen.get("total_new_records", 0)
    print("TOTAL_NEW_RECORDS:", total_new_records)

    if MAIL_ENABLED is False:
        print("No se enviará correo: MAIL_ENABLED es False.")
        return False

    if total_new_records <= 0:
        print("No se enviará correo: no hay registros nuevos.")
        return False

    if SMTP_HOST == "":
        print("No se enviará correo: SMTP_HOST está vacío.")
        return False

    if SMTP_FROM == "":
        print("No se enviará correo: SMTP_FROM está vacío.")
        return False

    if len(SMTP_TO_LIST) == 0:
        print("No se enviará correo: SMTP_TO_LIST está vacío.")
        return False

    cuerpo_texto = construir_cuerpo_correo_actualizacion_texto(resumen)
    cuerpo_html = construir_cuerpo_correo_actualizacion_html(resumen)

    mensaje = EmailMessage()
    mensaje["From"] = SMTP_FROM
    mensaje["To"] = ", ".join(SMTP_TO_LIST)
    mensaje["Subject"] = (
        f"Actualización de expedientes CJJ: "
        f"{total_new_records} registro(s) nuevo(s)"
    )

    mensaje.set_content(cuerpo_texto)
    mensaje.add_alternative(cuerpo_html, subtype="html")

    try:
        print("Intentando conectar a SMTP y enviar correo de actualización...")

        respuesta = await aiosmtplib.send(
            mensaje,
            hostname=SMTP_HOST,
            port=SMTP_PORT,
            username=SMTP_USERNAME,
            password=SMTP_PASSWORD,
            start_tls=True,
            recipients=SMTP_TO_LIST,
        )

        print("Correo de actualización enviado correctamente.")
        print("Respuesta SMTP:", respuesta)
        print("=========== FIN ENVIO ACTUALIZACION ===========")
        return True

    except Exception as error:
        print("Error al enviar correo de actualización:")
        print(str(error))
        print("=========== FIN ENVIO ACTUALIZACION ===========")
        return False


async def enviar_correo_advertencia_sin_novedades(resumen, dias_sin_novedad):
    """
    Envía advertencia cuando se acumulan días hábiles sin notificación de acuerdo.

    Interactúa con:
    - configuración SMTP del sistema.
    - resumen generado en app.main.
    """
    print("========== INICIO ENVIO ADVERTENCIA ==========")
    print("MAIL_ENABLED:", MAIL_ENABLED)
    print("SMTP_HOST:", SMTP_HOST)
    print("SMTP_PORT:", SMTP_PORT)
    print("SMTP_USERNAME:", SMTP_USERNAME)
    print("SMTP_FROM:", SMTP_FROM)
    print("SMTP_TO_LIST:", SMTP_TO_LIST)
    print("DIAS_SIN_NOVEDAD:", dias_sin_novedad)

    if MAIL_ENABLED is False:
        print("No se enviará advertencia: MAIL_ENABLED es False.")
        return False

    if SMTP_HOST == "":
        print("No se enviará advertencia: SMTP_HOST está vacío.")
        return False

    if SMTP_FROM == "":
        print("No se enviará advertencia: SMTP_FROM está vacío.")
        return False

    if len(SMTP_TO_LIST) == 0:
        print("No se enviará advertencia: SMTP_TO_LIST está vacío.")
        return False

    cuerpo_texto = construir_cuerpo_correo_advertencia_texto(resumen, dias_sin_novedad)
    cuerpo_html = construir_cuerpo_correo_advertencia_html(resumen, dias_sin_novedad)

    mensaje = EmailMessage()
    mensaje["From"] = SMTP_FROM
    mensaje["To"] = ", ".join(SMTP_TO_LIST)
    mensaje["Subject"] = (
        f"Advertencia: {dias_sin_novedad} días hábiles sin notificación de acuerdo"
    )

    mensaje.set_content(cuerpo_texto)
    mensaje.add_alternative(cuerpo_html, subtype="html")

    try:
        print("Intentando conectar a SMTP y enviar correo de advertencia...")

        respuesta = await aiosmtplib.send(
            mensaje,
            hostname=SMTP_HOST,
            port=SMTP_PORT,
            username=SMTP_USERNAME,
            password=SMTP_PASSWORD,
            start_tls=True,
            recipients=SMTP_TO_LIST,
        )

        print("Correo de advertencia enviado correctamente.")
        print("Respuesta SMTP:", respuesta)
        print("=========== FIN ENVIO ADVERTENCIA ===========")
        return True

    except Exception as error:
        print("Error al enviar correo de advertencia:")
        print(str(error))
        print("=========== FIN ENVIO ADVERTENCIA ===========")
        return False

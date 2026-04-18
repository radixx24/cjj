"""
Funciones de normalización y transformación de datos del CJJ.

Interactúa con:
- nombres de juzgados del catálogo.
- registros del endpoint forean_expedient.
"""

import hashlib
from datetime import datetime


def normalizar_texto(texto):
    """
    Normaliza cadenas para comparar nombres de juzgados.

    Interactúa con:
    - nombres del JSON del catálogo de juzgados.
    - nombre_oficial definido en la configuración.
    """
    if texto is None:
        return ""

    texto_limpio = texto.strip().upper()
    texto_limpio = " ".join(texto_limpio.split())
    return texto_limpio


def parsear_fecha_iso(fecha_texto):
    """
    Convierte una fecha ISO del JSON a objeto datetime.

    Interactúa con:
    - campos de fecha del JSON como FCH_PRO, FCH_ACU y FCH_RES.
    """
    if fecha_texto is None:
        return None

    fecha_limpia = str(fecha_texto).strip()

    if fecha_limpia == "":
        return None

    if fecha_limpia.endswith("Z"):
        fecha_limpia = fecha_limpia.replace("Z", "+00:00")

    try:
        return datetime.fromisoformat(fecha_limpia)
    except ValueError:
        return None


def normalizar_resultado_expediente(item):
    """
    Toma un registro del endpoint forean_expedient y lo normaliza.

    Interactúa con:
    - campos del JSON:
      EXP, CVE_JUZ, FCH_PRO, BOLETIN2, BOLETIN3, FCH_ACU, BOLETIN,
      TIPO, NOTIFICACI, DI, FCH_RES, DESCRIP, aut_names, dem_names,
      pro_names, act_names
    """
    registro = {
        "expediente": item.get("EXP"),
        "clave_juzgado": item.get("CVE_JUZ"),
        "fecha_promocion": parsear_fecha_iso(item.get("FCH_PRO")),
        "fecha_acuerdo": parsear_fecha_iso(item.get("FCH_ACU")),
        "boletin_principal": item.get("BOLETIN2"),
        "boletin_secundario": item.get("BOLETIN3"),
        "numero_boletin": item.get("BOLETIN"),
        "tipo": item.get("TIPO"),
        "notificacion": item.get("NOTIFICACI"),
        "di": item.get("DI"),
        "fecha_resolucion": parsear_fecha_iso(item.get("FCH_RES")),
        "descripcion": item.get("DESCRIP"),
        "autores": item.get("aut_names"),
        "demandados": item.get("dem_names"),
        "promoventes": item.get("pro_names"),
        "actores": item.get("act_names"),
    }

    return registro


def construir_fingerprint_registro(registro):
    """
    Genera una huella única estable para evitar duplicados.

    Interactúa con:
    - los campos normalizados del registro del expediente.
    - el modelo BulletinRecord.fingerprint en base de datos.
    """
    partes = [
        str(registro.get("expediente") or ""),
        str(registro.get("clave_juzgado") or ""),
        str(registro.get("fecha_promocion") or ""),
        str(registro.get("fecha_acuerdo") or ""),
        str(registro.get("boletin_principal") or ""),
        str(registro.get("boletin_secundario") or ""),
        str(registro.get("numero_boletin") or ""),
        str(registro.get("tipo") or ""),
        str(registro.get("notificacion") or ""),
        str(registro.get("di") or ""),
        str(registro.get("fecha_resolucion") or ""),
        str(registro.get("descripcion") or ""),
        str(registro.get("autores") or ""),
        str(registro.get("demandados") or ""),
        str(registro.get("promoventes") or ""),
        str(registro.get("actores") or ""),
    ]

    cadena_base = "||".join(partes)
    return hashlib.sha256(cadena_base.encode("utf-8")).hexdigest()
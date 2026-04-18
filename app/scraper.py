"""
Lógica del scraper del CJJ.

Interactúa con:
- app.http_client para hacer peticiones HTTP.
- app.normalizers para normalizar resultados.
- app.config para endpoints y expedientes configurados.
"""

from app.config import URL_JUZGADOS
from app.config import URL_PASO_JUZGADO
from app.config import URL_EXPEDIENTE
from app.config import JUZGADOS_Y_EXPEDIENTES

from app.http_client import hacer_peticion_get
from app.normalizers import normalizar_texto
from app.normalizers import normalizar_resultado_expediente


def obtener_catalogo_juzgados():
    """
    Obtiene el catálogo de juzgados foráneos.

    Interactúa con:
    - endpoint URL_JUZGADOS.
    """
    data = hacer_peticion_get(URL_JUZGADOS)
    return data


def construir_mapa_juzgados(catalogo):
    """
    Construye un diccionario:
    nombre_normalizado -> datos del juzgado

    Interactúa con:
    - catalogo['data']
    - campos: value, name, secretary, position, address
    """
    mapa = {}

    lista_juzgados = catalogo.get("data", [])

    for item in lista_juzgados:
        nombre = item.get("name", "")
        clave = item.get("value", "")

        nombre_normalizado = normalizar_texto(nombre)

        mapa[nombre_normalizado] = {
            "clave": clave,
            "nombre": item.get("name"),
            "secretario": item.get("secretary"),
            "puesto": item.get("position"),
            "direccion": item.get("address"),
        }

    return mapa


def obtener_detalle_juzgado(clave_juzgado):
    """
    Obtiene el detalle/intermedio del juzgado seleccionado.

    Interactúa con:
    - endpoint URL_PASO_JUZGADO
    - parámetro GET 'juzgado'
    - parámetro GET 'judged'
    - parámetro GET 'url'
    """
    params = {
        "valor": "2",
        "exp": "",
        "dtFecha": "",
        "juzgado": clave_juzgado,
        "btnBuscar": "Buscar",
        "paso": "2",
        "NuevoGrupo": "on",
        "url": "bulletin/forean_judge",
        "judged": clave_juzgado,
    }

    data = hacer_peticion_get(URL_PASO_JUZGADO, params=params)
    return data


def consultar_expediente(clave_juzgado, expediente):
    """
    Consulta extractos por expediente.

    Interactúa con:
    - endpoint URL_EXPEDIENTE
    - parámetro GET 'judged'
    - parámetro GET 'expedient'
    - parámetro GET 'url'
    """
    params = {
        "judged": clave_juzgado,
        "expedient": expediente,
        "url": "bulletin/forean_expedient"
    }

    data = hacer_peticion_get(URL_EXPEDIENTE, params=params)
    return data


def resolver_clave_juzgado(nombre_oficial, mapa_juzgados):
    """
    Resuelve la clave interna del juzgado a partir del catálogo.

    Interactúa con:
    - nombre_oficial definido en configuración.
    - mapa_juzgados construido desde el catálogo.
    """
    nombre_normalizado = normalizar_texto(nombre_oficial)

    if nombre_normalizado in mapa_juzgados:
        return mapa_juzgados[nombre_normalizado]

    return None


def ejecutar_scraper():
    """
    Ejecuta todo el scraper y devuelve datos listos para persistencia.

    Interactúa con:
    - JUZGADOS_Y_EXPEDIENTES
    - catálogo de juzgados
    - detalle del juzgado
    - endpoint de consulta por expediente
    """
    resultado_final = []

    catalogo = obtener_catalogo_juzgados()
    mapa_juzgados = construir_mapa_juzgados(catalogo)

    for clave_local, configuracion in JUZGADOS_Y_EXPEDIENTES.items():
        nombre_oficial = configuracion.get("nombre_oficial")
        expedientes = configuracion.get("expedientes", [])

        datos_juzgado = resolver_clave_juzgado(nombre_oficial, mapa_juzgados)

        if datos_juzgado is None:
            bloque_error = {
                "juzgado_local": clave_local,
                "nombre_oficial": nombre_oficial,
                "clave_juzgado": None,
                "error": "No se encontró el juzgado en el catálogo",
                "detalle_juzgado": [],
                "consultas": []
            }
            resultado_final.append(bloque_error)
            continue

        clave_juzgado = datos_juzgado["clave"]
        detalle_juzgado = obtener_detalle_juzgado(clave_juzgado)

        bloque_juzgado = {
            "juzgado_local": clave_local,
            "nombre_oficial": nombre_oficial,
            "clave_juzgado": clave_juzgado,
            "catalogo_juzgado": datos_juzgado,
            "detalle_juzgado": detalle_juzgado.get("data", []),
            "consultas": []
        }

        for expediente in expedientes:
            respuesta_expediente = consultar_expediente(clave_juzgado, expediente)
            registros = respuesta_expediente.get("data", [])

            resultados_normalizados = []

            for item in registros:
                resultado_normalizado = normalizar_resultado_expediente(item)
                resultados_normalizados.append(resultado_normalizado)

            bloque_consulta = {
                "expediente_buscado": expediente,
                "total_resultados": len(resultados_normalizados),
                "resultados": resultados_normalizados
            }

            bloque_juzgado["consultas"].append(bloque_consulta)

        resultado_final.append(bloque_juzgado)

    return resultado_final
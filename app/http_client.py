"""
Cliente HTTP síncrono para consultar la API del CJJ.

Interactúa con:
- app.config.URL_JUZGADOS
- app.config.URL_PASO_JUZGADO
- app.config.URL_EXPEDIENTE
- app.config.HEADERS
"""

import requests
from app.config import HEADERS


def hacer_peticion_get(url, params=None):
    """
    Ejecuta una petición GET y devuelve el JSON.

    Interactúa con:
    - la URL del endpoint recibida en 'url'.
    - los parámetros GET recibidos en 'params'.
    - HEADERS definidos en configuración.
    """
    response = requests.get(
        url,
        headers=HEADERS,
        params=params,
        timeout=30
    )
    response.raise_for_status()
    return response.json()
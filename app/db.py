"""
Configuración de Tortoise ORM y utilidades de conexión.

Interactúa con:
- app.models para registrar los modelos ORM.
- DATABASE_URL definida en app.config.
"""

from tortoise import Tortoise
from app.config import DATABASE_URL


TORTOISE_ORM = {
    "connections": {
        "default": DATABASE_URL
    },
    "apps": {
        "models": {
            "models": ["app.models", "aerich.models"],
            "default_connection": "default",
        }
    },
    "use_tz": True,
    "timezone": "UTC",
}


async def init_db():
    """
    Inicializa la conexión ORM.

    Interactúa con:
    - TORTOISE_ORM para registrar conexión y modelos.
    """
    await Tortoise.init(config=TORTOISE_ORM)


async def close_db():
    """
    Cierra conexiones abiertas del ORM.

    Interactúa con:
    - conexiones activas de Tortoise.
    """
    await Tortoise.close_connections()
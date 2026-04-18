"""
Configuración general del scraper.

Interactúa con:
- variables de entorno del sistema mediante dotenv.
- configuración de búsqueda de juzgados y expedientes.
- parámetros de correo SMTP.
"""

import os
from dotenv import load_dotenv


load_dotenv()


URL_JUZGADOS = "https://api.cjj.gob.mx/bulletin/foraneos_judges?url=bulletin/foraneos_judges"
URL_PASO_JUZGADO = "https://api.cjj.gob.mx/bulletin/forean_judge"
URL_EXPEDIENTE = "https://api.cjj.gob.mx/bulletin/forean_expedient"

HEADERS = {
    "User-Agent": "Mozilla/5.0",
    "Accept": "application/json, text/plain, */*",
    "Referer": "https://cjj.gob.mx/bulletin",
}

DATABASE_URL = os.getenv(
    "DATABASE_URL",
    "postgres://postgres:postgres@localhost:5432/cjj_scraper"
)

MAIL_ENABLED = os.getenv("MAIL_ENABLED", "True").strip().lower() == "true"
SMTP_HOST = os.getenv("SMTP_HOST", "")
SMTP_PORT = int(os.getenv("SMTP_PORT", "587"))
SMTP_USERNAME = os.getenv("SMTP_USERNAME", "")
SMTP_PASSWORD = os.getenv("SMTP_PASSWORD", "")
SMTP_FROM = os.getenv("SMTP_FROM", "")

SMTP_TO_RAW = os.getenv("SMTP_TO", "")
SMTP_TO_LIST = []

for correo in SMTP_TO_RAW.split(","):
    correo_limpio = correo.strip()

    if correo_limpio != "":
        SMTP_TO_LIST.append(correo_limpio)

JUZGADOS_Y_EXPEDIENTES = {
    "primero_civil_pv": {
        "nombre_oficial": "JUZGADO PRIMERO CIVIL DE PUERTO VALLARTA",
        "expedientes": [
            "45/2024",
            "738/2023",
            "193/2024",
            "542/2024",
            "461/2017",
        ]
    },
    "segundo_civil_pv": {
        "nombre_oficial": "JUZGADO SEGUNDO CIVIL DE PUERTO VALLARTA",
        "expedientes": [
            "306/2025",
            "815/2019",
            "705/2021",
            "455/2025",
            "321/2025",
        ]
    },
    "tercero_civil_pv": {
        "nombre_oficial": "JUZGADO TERCERO CIVIL DE PUERTO VALLARTA",
        "expedientes": [
            "42/2024",
            "508/2022",
            "796/2023",
        ]
    },
    "cuarto_civil_pv": {
        "nombre_oficial": "JUZGADO CUARTO CIVIL DE PUERTO VALLARTA",
        "expedientes": [
            "785/2011",
            "643/2022",
            "1244/2012",
            "211/2022",
        ]
    },
    "quinto_civil_pv": {
        "nombre_oficial": "JUZGADO QUINTO CIVIL DE PUERTO VALLARTA",
        "expedientes": [
            "179/2020",
            "573/2024",
            "72/2025",
            "16/2023",
        ]
    }
}
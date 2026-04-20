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


def obtener_entero_positivo(nombre_variable, valor_por_defecto):
    """
    Lee una variable de entorno como entero positivo.

    Si el valor no es válido o es menor a 1, aplica el valor por defecto.
    """
    valor_crudo = os.getenv(nombre_variable, str(valor_por_defecto))

    try:
        valor = int(str(valor_crudo).strip())
    except ValueError:
        return valor_por_defecto

    if valor < 1:
        return valor_por_defecto

    return valor


WARNING_BUSINESS_DAYS_WITHOUT_ACUERDO = obtener_entero_positivo(
    "WARNING_BUSINESS_DAYS_WITHOUT_ACUERDO",
    3
)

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
            "1175/2011",
            "510/2016",
            "58/2018",
            "143/2018",
            "94/2018",
            "470/2021",
            "641/2021",
            "387/2022",
            "324/2023",
            "179/2024",
            "372/2024",
            "457/2025",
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
            "568/2007",
            "117/2027",
            "775/2019",
            "400/2022",
            "610/2022",
            "149/2023",
            "278/2023",
            "176/2024",
            "313/2024",
        ]
    },
    "tercero_civil_pv": {
        "nombre_oficial": "JUZGADO TERCERO CIVIL DE PUERTO VALLARTA",
        "expedientes": [
            "42/2024",
            "508/2022",
            "796/2023",
            "810/2013",
            "850/2019",
            "376/2020",
            "112/2021",
            "257/2023",
            "399/2023",
            "189/2024",
        ]
    },
    "cuarto_civil_pv": {
        "nombre_oficial": "JUZGADO CUARTO CIVIL DE PUERTO VALLARTA",
        "expedientes": [
            "785/2011",
            "643/2022",
            "1244/2012",
            "211/2022",
            "64/2006",
            "1229/2009",
            "153/2021",
            "376/2023",
            "61/2024",
            "106/2024",
            "190/2024",
            "294/2024",
            "55/2025",
            "341/2025",
        ]
    },
    "quinto_civil_pv": {
        "nombre_oficial": "JUZGADO QUINTO CIVIL DE PUERTO VALLARTA",
        "expedientes": [
            "179/2020",
            "573/2024",
            "72/2025",
            "16/2023",
            "422/2021",
            "149/2022",
            "627/2022",
            "16/2023",
            "470/2023",
            "110/2024",
            "47/2025",
        ]
    }
}

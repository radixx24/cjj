"""
Utilidades para manejo de días hábiles.

Interactúa con:
- app.main para saber si la corrida actual debe contar en la racha.
"""

from datetime import timedelta


def es_dia_habil(fecha):
    """
    Indica si una fecha es día hábil de lunes a viernes.

    Interactúa con:
    - objetos date usados por app.main.
    """
    if fecha.weekday() >= 5:
        return False

    return True


def siguiente_dia(fecha):
    """
    Devuelve la fecha siguiente.

    Interactúa con:
    - objetos date usados por app.main.
    """
    return fecha + timedelta(days=1)


def contar_dias_habiles_entre(fecha_inicio, fecha_fin):
    """
    Cuenta días hábiles entre dos fechas excluyendo la fecha_inicio
    e incluyendo la fecha_fin.

    Interactúa con:
    - app.main para detectar si hay continuidad entre corridas.
    """
    if fecha_inicio is None:
        return 0

    if fecha_fin <= fecha_inicio:
        return 0

    contador = 0
    actual = fecha_inicio

    while actual < fecha_fin:
        actual = siguiente_dia(actual)

        if es_dia_habil(actual) is True:
            contador = contador + 1

    return contador
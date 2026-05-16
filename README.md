# Prototipo funcional: gestor de notificaciones judiciales CJJ

Este prototipo implementa una API Django REST Framework para registrar expedientes judiciales, compartirlos con usuarios mediante roles, ejecutar scraping mediante `management command`, guardar historial de notificaciones en PostgreSQL y exponer endpoints protegidos por JWT.

## Estructura principal

```text
judicial_notifications_prototype/
├── core/
│   ├── settings.py
│   ├── urls.py
│   ├── asgi.py
│   └── wsgi.py
├── users/
│   ├── models.py
│   ├── serializers.py
│   ├── views.py
│   └── urls.py
├── cases/
│   ├── models.py
│   ├── serializers.py
│   ├── permissions.py
│   ├── services.py
│   ├── views.py
│   └── urls.py
├── notifications/
│   ├── models.py
│   ├── serializers.py
│   ├── views.py
│   └── urls.py
├── scraping/
│   ├── models.py
│   ├── business_days.py
│   ├── http_client.py
│   ├── normalizers.py
│   ├── scraper_service.py
│   ├── repository.py
│   ├── mailer.py
│   └── management/commands/scrape_case_notifications.py
├── audit/
│   ├── models.py
│   └── services.py
├── requirements.txt
├── .env.example
└── manage.py
```

## Nota sobre el usuario personalizado

El sistema real ya tiene un `User` personalizado. Por eso, los modelos nuevos usan `settings.AUTH_USER_MODEL` y no importan directamente `users.User`.

Este paquete incluye una app `users` mínima para que el prototipo pueda correr aislado. En tu proyecto real puedes conservar tu `users.models.User` existente y copiar únicamente las apps nuevas: `cases`, `notifications`, `scraping` y `audit`.

## Instalación local

```bash
python -m venv venv
source venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
```

Crea la base de datos PostgreSQL:

```bash
sudo -u postgres psql
CREATE DATABASE judicial_notifications;
CREATE USER judicial_user WITH PASSWORD 'judicial_password';
GRANT ALL PRIVILEGES ON DATABASE judicial_notifications TO judicial_user;
\q
```

Ajusta `.env`:

```env
DATABASE_NAME=judicial_notifications
DATABASE_USER=judicial_user
DATABASE_PASSWORD=judicial_password
DATABASE_HOST=127.0.0.1
DATABASE_PORT=5432
```

Ejecuta migraciones:

```bash
python manage.py makemigrations users cases notifications scraping audit
python manage.py migrate
python manage.py createsuperuser
python manage.py runserver
```

## Endpoints

### Autenticación

```text
POST /api/auth/register/
POST /api/auth/login/
POST /api/auth/refresh/
GET  /api/auth/me/
```

### Expedientes

```text
GET    /api/case-files/
POST   /api/case-files/
GET    /api/case-files/{id}/
PATCH  /api/case-files/{id}/
DELETE /api/case-files/{id}/
```

La consulta base siempre filtra por membresía:

```python
CaseFile.objects.filter(members__user=request.user)
```

### Miembros

```text
GET    /api/case-files/{id}/members/
POST   /api/case-files/{id}/members/
PATCH  /api/case-files/{id}/members/{member_id}/
DELETE /api/case-files/{id}/members/{member_id}/
```

### Notificaciones

```text
GET /api/case-files/{id}/notifications/
GET /api/notifications/
GET /api/notifications/{id}/
```

### Endpoint externo protegido con JWT

```text
GET /api/external/case-files/{id}/notifications/
```

## Roles

| Rol | Capacidades |
|---|---|
| owner | Ver, editar, eliminar, compartir, cambiar roles y ver notificaciones |
| admin | Ver, editar, compartir y ver notificaciones |
| viewer | Ver expediente y notificaciones |

## Scraping

El scraping no se ejecuta dentro de requests HTTP. Se ejecuta con:

```bash
python manage.py scrape_case_notifications
```

Flujo interno:

1. Lee expedientes activos desde `CaseFile`.
2. Consulta el catálogo de juzgados del CJJ.
3. Resuelve la clave del juzgado.
4. Consulta el expediente.
5. Normaliza resultados.
6. Genera fingerprint SHA-256.
7. Guarda solo registros nuevos en `CaseNotification`.
8. Registra la corrida en `ScrapeExecution`.
9. Actualiza `MonitoringState`.
10. Envía correo de actualización o advertencia si corresponde.

## Programación con cron

Ejemplo para correr cada día hábil a las 8:00:

```bash
crontab -e
```

```cron
0 8 * * 1-5 cd /ruta/al/proyecto && /ruta/al/proyecto/venv/bin/python manage.py scrape_case_notifications >> /var/log/cjj_scraper.log 2>&1
```

## Migración posterior a Celery

El command actual puede moverse a Celery sin cambiar la API:

- Redis como broker.
- Celery worker para ejecutar scraping.
- Celery Beat para programación.
- El command puede quedar como wrapper manual.

## Seguridad aplicada

- JWT obligatorio en endpoints privados.
- Querysets filtrados por `request.user`.
- Permisos por objeto para expedientes y notificaciones.
- Fingerprint único para deduplicación.
- Scraping fuera del ciclo HTTP.
- Variables de entorno para secretos.
- Auditoría de creación, edición, eliminación y cambios de miembros.
- Escape HTML en correos para datos provenientes del scraper.

## Documentación OpenAPI

```text
GET /api/schema/
GET /api/docs/
```
# cjj
# cjj

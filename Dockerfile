# ── Etapa base ────────────────────────────────────────────────────────────────
FROM python:3.11-slim

# Metadatos de la imagen
LABEL maintainer="Smart Grid BI"
LABEL description="Dashboard de análisis Smart Grid – Flask + PostgreSQL"

# Evita que Python genere archivos .pyc y hace que los logs salgan en tiempo real
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

# Directorio de trabajo dentro del contenedor
WORKDIR /app

# Instalar dependencias del sistema necesarias para psycopg2
RUN apt-get update && apt-get install -y --no-install-recommends \
        libpq-dev \
        gcc \
    && rm -rf /var/lib/apt/lists/*

# Copiar e instalar dependencias Python primero (aprovecha el caché de capas)
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copiar el resto del código fuente
COPY app.py .
COPY dashboard_data.json .
COPY templates/ ./templates/

# Exponer el puerto que usa Flask
EXPOSE 5000

# Variables de entorno con valores por defecto (se sobreescriben en despliegue)
ENV DB_HOST=db \
    DB_NAME=smartgrid \
    DB_USER=postgres \
    DB_PASS=postgres \
    FLASK_ENV=production

# Comando de arranque: gunicorn en producción (más robusto que el server de desarrollo)
# Instalar gunicorn ya que no estaba en requirements.txt
RUN pip install --no-cache-dir gunicorn

CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "2", "--timeout", "120", "app:app"]

# 🏙️ SmartGrid BI — Proyecto Smart City

> **Data Mart de Resiliencia Energética para la Red Eléctrica de Londres**  
> Monitoreo en tiempo real del consumo eléctrico, detección de anomalías e inteligencia operacional sobre la infraestructura de red.

---

## ⬇️ Descarga Requerida

> **El archivo de imagen Docker del dashboard (`smartgrid-bi.tar.gz`) no está incluido en este repositorio** porque supera el límite de tamaño de GitHub (117 MB > 100 MB).

**Descárgalo desde Google Drive antes de continuar:**

🔗 **[Descargar smartgrid-bi.tar.gz](https://drive.google.com/file/d/1t64JJPELciwt36y5fnV0a4ZCVFginHrs/view?usp=sharing)**

Una vez descargado, coloca el archivo en la **raíz del proyecto** (junto a `docker-compose.yaml`) antes de ejecutar los pasos de instalación.

---

## 📋 Tabla de Contenidos

- [Descarga Requerida](#️-descarga-requerida)
- [Descripción General](#descripción-general)
- [Arquitectura del Sistema](#arquitectura-del-sistema)
- [Tecnologías Utilizadas](#tecnologías-utilizadas)
- [Estructura del Repositorio](#estructura-del-repositorio)
- [Modelo de Datos (Data Mart)](#modelo-de-datos-data-mart)
- [Datos de Referencia](#datos-de-referencia)
- [Requisitos Previos](#requisitos-previos)
- [Instalación y Puesta en Marcha](#instalación-y-puesta-en-marcha)
- [Servicios Disponibles](#servicios-disponibles)

---

## 📖 Descripción General

**SmartGrid BI** es una plataforma de Business Intelligence diseñada para analizar el consumo eléctrico doméstico en Londres. Procesa datos de medidores inteligentes (smart meters) con granularidad de **media hora**, identificando patrones de consumo, anomalías y el estado de la infraestructura eléctrica (transformadores y subestaciones).

El sistema implementa un **Data Mart estrella** sobre PostgreSQL, un pipeline ETL automatizado con **n8n**, y un **dashboard web** en Flask para la visualización de resultados.

---

## 🏗️ Arquitectura del Sistema

```
┌─────────────────────────────────────────────────────────────┐
│                    Docker Compose Stack                      │
│                                                             │
│  ┌──────────────┐    ┌──────────────┐    ┌──────────────┐  │
│  │    n8n ETL   │───▶│  PostgreSQL  │◀───│  SmartGrid   │  │
│  │  (puerto     │    │  Data Mart   │    │  Dashboard   │  │
│  │   5678)      │    │  (puerto     │    │  Flask App   │  │
│  │              │    │   5432)      │    │  (puerto     │  │
│  │  Pipelines   │    │              │    │   5000)      │  │
│  │  de carga    │    │  datamart_   │    │              │  │
│  │  CSV → DB    │    │  resiliencia │    │  Dashboards  │  │
│  └──────────────┘    └──────────────┘    └──────────────┘  │
│         ▲                                                   │
│         │  /data (volumen montado)                         │
│  ┌──────────────┐                                           │
│  │datos_smartcity│                                          │
│  │   (CSV files)│                                           │
│  └──────────────┘                                           │
└─────────────────────────────────────────────────────────────┘
```

El flujo de datos es el siguiente:

1. Los archivos **CSV** en `datos_smartcity/` son la fuente de datos bruta.
2. **n8n** ejecuta los workflows ETL que leen, transforman y cargan los datos en PostgreSQL.
3. **PostgreSQL** almacena el Data Mart con el esquema estrella (dimensiones + hechos).
4. El **Dashboard Flask** (SmartGrid BI) consulta la base de datos y presenta los KPIs y visualizaciones.

---

## 🛠️ Tecnologías Utilizadas

| Componente | Tecnología | Versión |
|---|---|---|
| Base de Datos | PostgreSQL | 18 |
| ETL / Orquestación | n8n | Latest |
| Dashboard Web | Python / Flask | 3.11 |
| Servidor WSGI | Gunicorn | Latest |
| Contenerización | Docker / Docker Compose | 3.8 |
| ORM / Driver DB | psycopg2 | - |

---

## 📁 Estructura del Repositorio

```
proyecto_smartcity/
│
├── 📄 docker-compose.yaml      # Orquestación de los 3 servicios (DB, n8n, Web)
├── 📄 Dockerfile               # Imagen del dashboard Flask (SmartGrid BI)
├── 📄 script.sql               # DDL del Data Mart (tablas, constraints, reset)
├── 📄 n8n.json                 # Exportación de los workflows ETL de n8n
├── 📦 smartgrid-bi.tar.gz      # Imagen Docker pre-construida del dashboard
│
└── 📂 datos_smartcity/         # Fuentes de datos CSV (montadas en n8n)
    ├── block_0.csv             # Lecturas de consumo eléctrico por medidor
    ├── informations_households.csv  # Información demográfica (ACORN) de hogares
    ├── criticality.csv         # Niveles de criticidad y umbrales (kWh)
    ├── infrastructure.csv      # Transformadores y subestaciones
    ├── geography.csv           # Distritos y códigos postales de Londres
    └── time.csv                # Dimensión temporal pre-procesada
```

---

## 🗄️ Modelo de Datos (Data Mart)

El Data Mart implementa un **esquema estrella** optimizado para análisis de consumo energético y resiliencia de red.

### Diagrama Entidad-Relación

```
         ┌─────────────────┐
         │   dim_tiempo    │
         │─────────────────│
         │ id_tiempo (PK)  │
         │ fecha_hora      │
         │ anio, mes, dia  │
         │ hora, minuto    │
         │ dia_semana      │
         │ es_fin_semana   │
         └────────┬────────┘
                  │
    ┌─────────────┼──────────────────────────┐
    │             │                          │
    ▼             ▼                          ▼
┌───────────────────────────┐    ┌─────────────────────┐
│   fact_consumo_mediahora  │    │  fact_evento_anomalo │
│───────────────────────────│    │─────────────────────│
│ id_consumo (PK)           │    │ id_evento (PK)      │
│ id_medidor (FK)           │    │ id_medidor (FK)     │
│ id_tiempo (FK)            │    │ id_tiempo (FK)      │
│ id_criticidad (FK)        │    │ id_criticidad (FK)  │
│ consumo_kwh               │    │ consumo_kwh         │
│ es_anomalo                │    │ consumo_promedio_   │
│ fecha_carga               │    │   hogar             │
└───────────────────────────┘    │ desviacion_consumo  │
    │                            │ tipo_evento         │
    │                            │ (PICO/CAIDA/        │
    │                            │  CERO_CONSUMO/      │
    │                            │  ATIPICO)           │
    │                            └─────────────────────┘
    │
    ▼
┌─────────────────────┐
│    dim_medidor      │◀──── dim_acorn (demografía ACORN)
│─────────────────────│◀──── dim_geografia (distritos Londres)
│ id_medidor (PK)     │◀──── dim_infraestructura (SCD Tipo 2)
│ lcl_id              │
│ id_acorn (FK)       │
│ id_geografia (FK)   │
│ id_infraestructura  │
│   (FK)              │
└─────────────────────┘
```

### Tablas de Dimensión

| Tabla | Descripción |
|---|---|
| `dim_tiempo` | Dimensión temporal con granularidad de 30 minutos |
| `dim_acorn` | Clasificación demográfica ACORN de los hogares |
| `dim_geografia` | Distritos y códigos postales de Londres |
| `dim_infraestructura` | Transformadores y subestaciones (**SCD Tipo 2**) |
| `dim_medidor` | Tabla puente que integra medidor ↔ hogar ↔ zona ↔ infraestructura |
| `dim_criticidad` | Niveles de consumo: NORMAL / MEDIUM / HIGH / CRITICAL |

### Tablas de Hechos

| Tabla | Descripción | Granularidad |
|---|---|---|
| `fact_consumo_mediahora` | Registro estándar de consumo cada 30 min | Por medidor / por media hora |
| `fact_evento_anomalo` | Eventos de consumo anómalo con clasificación | Por evento detectado |

> **Nota:** `dim_infraestructura` implementa **Slowly Changing Dimension Tipo 2 (SCD-2)** para rastrear cambios históricos en el estado de salud de los transformadores.

---

## 📊 Datos de Referencia

### Niveles de Criticidad (`criticality.csv`)

| Nivel | Descripción | Rango (kWh) |
|---|---|---|
| NORMAL | Consumo estándar esperado | 0.0 – 2.0 |
| MEDIUM | Consumo ligeramente elevado | 2.0 – 5.0 |
| HIGH | Consumo alto, requiere atención | 5.0 – 10.0 |
| CRITICAL | Consumo extremo o posible anomalía | > 10.0 |

### Tipos de Eventos Anómalos

| Tipo | Descripción |
|---|---|
| `PICO` | Consumo muy por encima del promedio |
| `CAIDA` | Caída brusca del consumo |
| `CERO_CONSUMO` | Consumo registrado como cero |
| `ATIPICO` | Patrón estadísticamente inusual |

### Cobertura Geográfica

El dataset cubre **33 distritos de Londres**, desde el centro (City of London, Westminster) hasta los boroughs periféricos (Hillingdon, Havering, Enfield), mapeados con sus códigos postales.

### Infraestructura Eléctrica

- **50 activos de red** catalogados en `infrastructure.csv`
- Tipos: `LOCAL_TRANSFORMER` y `SUBSTATION`
- Estados de salud: `OPTIMAL`, `WARNING`, `CRITICAL`

---

## ✅ Requisitos Previos

- [Docker Desktop](https://www.docker.com/products/docker-desktop/) instalado y en ejecución
- Git (opcional, para clonar el repositorio)
- Al menos **4 GB de RAM** disponibles para Docker
- Puerto **5432**, **5678** y **5000** libres en el sistema

> ⚠️ **Importante:** Si ya tienes PostgreSQL instalado nativamente en Windows y corriendo en el puerto 5432, cambia el mapeo de puertos en `docker-compose.yaml` a `"5433:5432"` para evitar conflictos.

---

## 🚀 Instalación y Puesta en Marcha

### Paso 1 — Descargar y cargar la imagen del Dashboard

La imagen Docker del dashboard **no está en este repositorio** por su tamaño. Descárgala desde:

🔗 **[Descargar smartgrid-bi.tar.gz desde Google Drive](https://drive.google.com/file/d/1t64JJPELciwt36y5fnV0a4ZCVFginHrs/view?usp=sharing)**

Coloca el archivo descargado en la raíz del proyecto y luego cárgalo en Docker:

```bash
docker load -i smartgrid-bi.tar.gz
```

### Paso 2 — Levantar todos los servicios

```bash
docker compose up -d
```

Esto levantará los 3 contenedores en orden:
1. `smartcity_postgres` — La base de datos (espera a que el healthcheck pase)
2. `smartcity_n8n` — El servidor ETL (depende de la base de datos)
3. `smartgrid_web` — El dashboard (espera a que la base de datos esté sana)

### Paso 3 — Inicializar el esquema de la base de datos

Conecta a PostgreSQL y ejecuta el script DDL:

```bash
# Opción A: desde la terminal del contenedor
docker exec -i smartcity_postgres psql -U admin -d datamart_resiliencia < script.sql

# Opción B: con psql local apuntando al contenedor
psql -h localhost -p 5432 -U admin -d datamart_resiliencia -f script.sql
```

> La contraseña es: `superpassword123`

### Paso 4 — Ejecutar el ETL con n8n

1. Abre el editor de n8n en tu navegador: **http://localhost:5678**
2. Importa el archivo `n8n.json` desde el menú **Settings → Import from file**
3. Activa y ejecuta los workflows en el orden indicado dentro del flujo
4. Los CSV de `datos_smartcity/` son accesibles dentro del contenedor en la ruta `/data/`

### Paso 5 — Verificar el Dashboard

Abre el dashboard en tu navegador: **http://localhost:5000**

---

## 🖥️ Servicios Disponibles

| Servicio | URL | Descripción |
|---|---|---|
| 📊 SmartGrid Dashboard | http://localhost:5000 | Dashboard BI de consumo y anomalías |
| ⚙️ n8n ETL Editor | http://localhost:5678 | Editor visual de workflows ETL |
| 🐘 PostgreSQL | localhost:5432 | Base de datos (usuario: `admin`) |

### Credenciales de la Base de Datos

| Parámetro | Valor |
|---|---|
| Host | `localhost` |
| Puerto | `5432` |
| Base de Datos | `datamart_resiliencia` |
| Usuario | `admin` |
| Contraseña | `superpassword123` |

---

## 🔧 Comandos Útiles

```bash
# Ver logs de todos los servicios
docker compose logs -f

# Ver logs de un servicio específico
docker compose logs -f db
docker compose logs -f n8n
docker compose logs -f web

# Detener todos los servicios
docker compose down

# Detener y eliminar volúmenes (reset completo de datos)
docker compose down -v

# Reiniciar un servicio específico
docker compose restart web

# Conectarse a la base de datos
docker exec -it smartcity_postgres psql -U admin -d datamart_resiliencia
```

---

*Proyecto desarrollado como solución de Data Mart para análisis de resiliencia energética en redes eléctricas inteligentes.*

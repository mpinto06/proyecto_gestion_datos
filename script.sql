
-- 1. Dimensión del Tiempo
CREATE TABLE dim_tiempo (
    id_tiempo SERIAL PRIMARY KEY,
    fecha_hora TIMESTAMP NOT NULL UNIQUE,
    anio INT NOT NULL,
    trimestre INT NOT NULL,
    mes INT NOT NULL,
    dia INT NOT NULL,
    hora INT NOT NULL,
    minuto INT NOT NULL,
    dia_semana VARCHAR(20),
    es_fin_semana BOOLEAN NOT NULL,

    CHECK (trimestre BETWEEN 1 AND 4),
    CHECK (mes BETWEEN 1 AND 12),
    CHECK (dia BETWEEN 1 AND 31),
    CHECK (hora BETWEEN 0 AND 23),
    CHECK (minuto IN (0, 30))
);

-- 2. Dimensión Demográfica (ACORN)
CREATE TABLE dim_acorn (
    id_acorn SERIAL PRIMARY KEY,
    codigo_acorn VARCHAR(50) UNIQUE NOT NULL,
    grupo_acorn VARCHAR(150)
);

-- 3. Dimensión Geográfica
CREATE TABLE dim_geografia (
    id_geografia SERIAL PRIMARY KEY,
    ciudad VARCHAR(100) DEFAULT 'Londres',
    nombre_distrito VARCHAR(100) UNIQUE NOT NULL, 
    codigo_postal VARCHAR(20)
);

-- 4. Dimensión de Infraestructura (SCD Tipo 2)
CREATE TABLE dim_infraestructura (
    id_infraestructura SERIAL PRIMARY KEY,
    codigo_transformador VARCHAR(50) UNIQUE NOT NULL,
    tipo_infraestructura VARCHAR(50) NOT NULL, 
    estado_salud VARCHAR(30) NOT NULL,
    valido_desde TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    valido_hasta TIMESTAMP DEFAULT '9999-12-31',
    es_actual BOOLEAN NOT NULL DEFAULT TRUE
);

-- 5. Dimensión del Medidor (El Puente)
CREATE TABLE dim_medidor (
    id_medidor SERIAL PRIMARY KEY,
    lcl_id VARCHAR(50) UNIQUE NOT NULL,
    
    id_acorn INT,
    id_geografia INT,
    id_infraestructura INT,

    FOREIGN KEY (id_acorn) REFERENCES dim_acorn(id_acorn),
    FOREIGN KEY (id_geografia) REFERENCES dim_geografia(id_geografia),
    FOREIGN KEY (id_infraestructura) REFERENCES dim_infraestructura(id_infraestructura)
);

-- 6. Dimensión de Criticidad
CREATE TABLE dim_criticidad (
    id_criticidad SERIAL PRIMARY KEY,
    nivel_criticidad VARCHAR(30) UNIQUE NOT NULL,
    descripcion TEXT,
    umbral_min_kwh NUMERIC(12,4),
    umbral_max_kwh NUMERIC(12,4),

    CHECK (nivel_criticidad IN ('NORMAL', 'MEDIUM', 'HIGH', 'CRITICAL'))
);

-- 7. Tabla de Hechos: Consumo Estándar
CREATE TABLE fact_consumo_mediahora (
    id_consumo BIGSERIAL PRIMARY KEY,
    id_medidor INT NOT NULL,
    id_tiempo INT NOT NULL,
    id_criticidad INT,

    consumo_kwh NUMERIC(12,4) NOT NULL,
    es_anomalo BOOLEAN NOT NULL DEFAULT FALSE,
    fecha_carga TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (id_medidor) REFERENCES dim_medidor(id_medidor),
    FOREIGN KEY (id_tiempo) REFERENCES dim_tiempo(id_tiempo),
    FOREIGN KEY (id_criticidad) REFERENCES dim_criticidad(id_criticidad),

    CHECK (consumo_kwh >= 0)
);

-- 8. Tabla de Hechos: Eventos Anómalos
CREATE TABLE fact_evento_anomalo (
    id_evento BIGSERIAL PRIMARY KEY,
    id_medidor INT NOT NULL,
    id_tiempo INT NOT NULL,
    id_criticidad INT NOT NULL,

    consumo_kwh NUMERIC(12,4) NOT NULL,
    consumo_promedio_hogar NUMERIC(12,4),
    desviacion_consumo NUMERIC(12,4),
    tipo_evento VARCHAR(50) NOT NULL,
    
    fecha_carga TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (id_medidor) REFERENCES dim_medidor(id_medidor),
    FOREIGN KEY (id_tiempo) REFERENCES dim_tiempo(id_tiempo),
    FOREIGN KEY (id_criticidad) REFERENCES dim_criticidad(id_criticidad),

    CHECK (tipo_evento IN ('PICO', 'CAIDA', 'CERO_CONSUMO', 'ATIPICO'))
);


TRUNCATE TABLE 
    bitacora_control_etl,
    fact_evento_anomalo,
    fact_consumo_mediahora,
    dim_medidor,
    dim_infraestructura,
    dim_geografia,
    dim_acorn,
    dim_criticidad,
    dim_tiempo
RESTART IDENTITY CASCADE;
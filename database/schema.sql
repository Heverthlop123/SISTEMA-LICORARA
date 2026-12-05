-- =============================================================================
-- SISTEMA DE GESTIÓN PARA UNA LICORERA (LA CAVA REAL)
-- Archivo: database/schema.sql
-- Motor objetivo: PostgreSQL 15+
-- Descripción: Definición física (DDL) de las 11 entidades del DER, llaves
--              primarias, llaves foráneas, restricciones de integridad
--              (RN-03, RNF-01, RNF-07) e índices de consulta.
-- =============================================================================

SET client_encoding = 'UTF8';

BEGIN;

-- =============================================================================
-- 1. ENTIDAD: ROL
-- Define los perfiles de autorización dentro del sistema.
-- =============================================================================
CREATE TABLE IF NOT EXISTS rol (
    id_rol INTEGER GENERATED ALWAYS AS IDENTITY,
    nombre VARCHAR(60) NOT NULL,
    descripcion VARCHAR(255),
    activo BOOLEAN NOT NULL DEFAULT TRUE,
    creado_en TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    actualizado_en TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_rol PRIMARY KEY (id_rol),
    CONSTRAINT uq_rol_nombre UNIQUE (nombre),
    CONSTRAINT chk_rol_nombre_no_vacio CHECK (char_length(btrim(nombre)) > 0)
);

COMMENT ON TABLE rol IS 'Perfiles y roles de acceso de los usuarios del sistema.';
COMMENT ON COLUMN rol.nombre IS 'Nombre único del rol (ej. Administrador, Vendedor/Cajero).';

-- =============================================================================
-- 2. ENTIDAD: USUARIO
-- Gestiona las cuentas del personal autorizado de la licorera.
-- Cumple RNF-01: almacena únicamente hash criptográfico de contraseña.
-- =============================================================================
CREATE TABLE IF NOT EXISTS usuario (
    id_usuario INTEGER GENERATED ALWAYS AS IDENTITY,
    id_rol INTEGER NOT NULL,
    nombre_completo VARCHAR(120) NOT NULL,
    username VARCHAR(50) NOT NULL,
    correo VARCHAR(120) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    telefono VARCHAR(25),
    activo BOOLEAN NOT NULL DEFAULT TRUE,
    ultimo_acceso TIMESTAMPTZ,
    creado_en TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    actualizado_en TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_usuario PRIMARY KEY (id_usuario),
    CONSTRAINT fk_usuario_rol FOREIGN KEY (id_rol)
        REFERENCES rol (id_rol) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT uq_usuario_username UNIQUE (username),
    CONSTRAINT uq_usuario_correo UNIQUE (correo),
    CONSTRAINT chk_usuario_nombre_no_vacio CHECK (char_length(btrim(nombre_completo)) > 0),
    CONSTRAINT chk_usuario_username_no_vacio CHECK (char_length(btrim(username)) >= 3),
    CONSTRAINT chk_usuario_correo_formato CHECK (position('@' IN correo) > 1),
    CONSTRAINT chk_usuario_password_hash_longitud CHECK (char_length(btrim(password_hash)) >= 20)
);

COMMENT ON TABLE usuario IS 'Usuarios internos con acceso al sistema según su rol asignado.';
COMMENT ON COLUMN usuario.password_hash IS 'Hash criptográfico de la contraseña (Argon2id/Bcrypt). Prohibido almacenar texto plano (RNF-01).';

-- =============================================================================
-- 3. ENTIDAD: CATEGORIA
-- Agrupa el catálogo de productos por familia comercial.
-- =============================================================================
CREATE TABLE IF NOT EXISTS categoria (
    id_categoria INTEGER GENERATED ALWAYS AS IDENTITY,
    nombre VARCHAR(80) NOT NULL,
    descripcion VARCHAR(255),
    requiere_mayoria_edad BOOLEAN NOT NULL DEFAULT TRUE,
    activo BOOLEAN NOT NULL DEFAULT TRUE,
    creado_en TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    actualizado_en TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_categoria PRIMARY KEY (id_categoria),
    CONSTRAINT uq_categoria_nombre UNIQUE (nombre),
    CONSTRAINT chk_categoria_nombre_no_vacio CHECK (char_length(btrim(nombre)) > 0)
);

COMMENT ON TABLE categoria IS 'Categorías comerciales del catálogo (Whisky, Vinos, Cervezas, Mezcladores, etc.).';

-- =============================================================================
-- 4. ENTIDAD: MARCA
-- Identifica las casas productoras o marcas comerciales de los productos.
-- =============================================================================
CREATE TABLE IF NOT EXISTS marca (
    id_marca INTEGER GENERATED ALWAYS AS IDENTITY,
    nombre VARCHAR(80) NOT NULL,
    pais_origen VARCHAR(60),
    descripcion VARCHAR(255),
    activo BOOLEAN NOT NULL DEFAULT TRUE,
    creado_en TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    actualizado_en TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_marca PRIMARY KEY (id_marca),
    CONSTRAINT uq_marca_nombre UNIQUE (nombre),
    CONSTRAINT chk_marca_nombre_no_vacio CHECK (char_length(btrim(nombre)) > 0)
);

COMMENT ON TABLE marca IS 'Marcas comerciales y casas fabricantes de las bebidas e insumos.';

-- =============================================================================
-- 5. ENTIDAD: PRODUCTO
-- Catálogo maestro de artículos comercializados y control de existencias.
-- Cumple RN-03 y RNF-07: precios y existencias nunca negativos.
-- =============================================================================
CREATE TABLE IF NOT EXISTS producto (
    id_producto INTEGER GENERATED ALWAYS AS IDENTITY,
    id_categoria INTEGER NOT NULL,
    id_marca INTEGER NOT NULL,
    codigo_sku VARCHAR(40) NOT NULL,
    codigo_barras VARCHAR(50),
    nombre VARCHAR(150) NOT NULL,
    presentacion VARCHAR(60) NOT NULL,
    volumen_ml INTEGER,
    grado_alcoholico NUMERIC(5,2),
    precio_compra NUMERIC(12,2) NOT NULL DEFAULT 0.00,
    precio_venta NUMERIC(12,2) NOT NULL,
    stock_actual INTEGER NOT NULL DEFAULT 0,
    stock_minimo INTEGER NOT NULL DEFAULT 5,
    activo BOOLEAN NOT NULL DEFAULT TRUE,
    creado_en TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    actualizado_en TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_producto PRIMARY KEY (id_producto),
    CONSTRAINT fk_producto_categoria FOREIGN KEY (id_categoria)
        REFERENCES categoria (id_categoria) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_producto_marca FOREIGN KEY (id_marca)
        REFERENCES marca (id_marca) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT uq_producto_codigo_sku UNIQUE (codigo_sku),
    CONSTRAINT uq_producto_codigo_barras UNIQUE (codigo_barras),
    CONSTRAINT chk_producto_sku_no_vacio CHECK (char_length(btrim(codigo_sku)) > 0),
    CONSTRAINT chk_producto_nombre_no_vacio CHECK (char_length(btrim(nombre)) > 0),
    CONSTRAINT chk_producto_presentacion_no_vacia CHECK (char_length(btrim(presentacion)) > 0),
    CONSTRAINT chk_producto_volumen_positivo CHECK (volumen_ml IS NULL OR volumen_ml > 0),
    CONSTRAINT chk_producto_grado_alcoholico CHECK (
        grado_alcoholico IS NULL OR (grado_alcoholico >= 0.00 AND grado_alcoholico <= 100.00)
    ),
    CONSTRAINT chk_producto_precio_compra_no_negativo CHECK (precio_compra >= 0.00),
    CONSTRAINT chk_producto_precio_venta_positivo CHECK (precio_venta > 0.00),
    CONSTRAINT chk_producto_stock_actual_no_negativo CHECK (stock_actual >= 0),
    CONSTRAINT chk_producto_stock_minimo_no_negativo CHECK (stock_minimo >= 0)
);

COMMENT ON TABLE producto IS 'Catálogo de productos con precios de referencia y existencias actuales (RN-03, RNF-07).';
COMMENT ON COLUMN producto.stock_actual IS 'Existencias disponibles en unidades; nunca puede ser menor que cero (RN-03).';

-- =============================================================================
-- 6. ENTIDAD: CLIENTE
-- Registro de compradores mayores de edad y cliente genérico de mostrador.
-- =============================================================================
CREATE TABLE IF NOT EXISTS cliente (
    id_cliente INTEGER GENERATED ALWAYS AS IDENTITY,
    tipo_documento VARCHAR(10) NOT NULL DEFAULT 'CC',
    numero_documento VARCHAR(30) NOT NULL,
    nombre_completo VARCHAR(150) NOT NULL,
    telefono VARCHAR(25),
    correo VARCHAR(120),
    direccion VARCHAR(200),
    fecha_nacimiento DATE,
    mayor_edad_verificado BOOLEAN NOT NULL DEFAULT TRUE,
    activo BOOLEAN NOT NULL DEFAULT TRUE,
    creado_en TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    actualizado_en TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_cliente PRIMARY KEY (id_cliente),
    CONSTRAINT uq_cliente_numero_documento UNIQUE (numero_documento),
    CONSTRAINT chk_cliente_tipo_documento CHECK (
        tipo_documento IN ('CC', 'CE', 'NIT', 'PAS', 'PPT')
    ),
    CONSTRAINT chk_cliente_documento_no_vacio CHECK (char_length(btrim(numero_documento)) > 0),
    CONSTRAINT chk_cliente_nombre_no_vacio CHECK (char_length(btrim(nombre_completo)) > 0),
    CONSTRAINT chk_cliente_correo_formato CHECK (correo IS NULL OR position('@' IN correo) > 1),
    CONSTRAINT chk_cliente_fecha_nacimiento_valida CHECK (
        fecha_nacimiento IS NULL OR fecha_nacimiento >= DATE '1900-01-01'
    ),
    CONSTRAINT chk_cliente_mayor_edad CHECK (mayor_edad_verificado = TRUE)
);

COMMENT ON TABLE cliente IS 'Clientes registrados (exclusivamente mayores de edad conforme a la normativa vigente).';

-- =============================================================================
-- 7. ENTIDAD: METODO_PAGO
-- Catálogo de formas de pago aceptadas en mostrador y domicilios.
-- =============================================================================
CREATE TABLE IF NOT EXISTS metodo_pago (
    id_metodo_pago INTEGER GENERATED ALWAYS AS IDENTITY,
    nombre VARCHAR(60) NOT NULL,
    descripcion VARCHAR(255),
    requiere_referencia BOOLEAN NOT NULL DEFAULT FALSE,
    activo BOOLEAN NOT NULL DEFAULT TRUE,
    creado_en TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    actualizado_en TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_metodo_pago PRIMARY KEY (id_metodo_pago),
    CONSTRAINT uq_metodo_pago_nombre UNIQUE (nombre),
    CONSTRAINT chk_metodo_pago_nombre_no_vacio CHECK (char_length(btrim(nombre)) > 0)
);

COMMENT ON TABLE metodo_pago IS 'Medios de pago habilitados para las transacciones de venta.';

-- =============================================================================
-- 8. ENTIDAD: VENTA
-- Cabecera transaccional de ventas realizadas en local o a domicilio.
-- =============================================================================
CREATE TABLE IF NOT EXISTS venta (
    id_venta INTEGER GENERATED ALWAYS AS IDENTITY,
    codigo_venta VARCHAR(30) NOT NULL,
    id_usuario INTEGER NOT NULL,
    id_cliente INTEGER,
    id_metodo_pago INTEGER NOT NULL,
    fecha_venta TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    tipo_entrega VARCHAR(20) NOT NULL DEFAULT 'MOSTRADOR',
    subtotal NUMERIC(12,2) NOT NULL DEFAULT 0.00,
    descuento_total NUMERIC(12,2) NOT NULL DEFAULT 0.00,
    impuesto_total NUMERIC(12,2) NOT NULL DEFAULT 0.00,
    total NUMERIC(12,2) NOT NULL DEFAULT 0.00,
    referencia_pago VARCHAR(80),
    estado VARCHAR(20) NOT NULL DEFAULT 'COMPLETADA',
    observaciones VARCHAR(255),
    creado_en TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    actualizado_en TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_venta PRIMARY KEY (id_venta),
    CONSTRAINT uq_venta_codigo_venta UNIQUE (codigo_venta),
    CONSTRAINT fk_venta_usuario FOREIGN KEY (id_usuario)
        REFERENCES usuario (id_usuario) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_venta_cliente FOREIGN KEY (id_cliente)
        REFERENCES cliente (id_cliente) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_venta_metodo_pago FOREIGN KEY (id_metodo_pago)
        REFERENCES metodo_pago (id_metodo_pago) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_venta_codigo_no_vacio CHECK (char_length(btrim(codigo_venta)) > 0),
    CONSTRAINT chk_venta_tipo_entrega CHECK (tipo_entrega IN ('MOSTRADOR', 'DOMICILIO')),
    CONSTRAINT chk_venta_estado CHECK (estado IN ('PENDIENTE', 'COMPLETADA', 'ANULADA')),
    CONSTRAINT chk_venta_subtotal_no_negativo CHECK (subtotal >= 0.00),
    CONSTRAINT chk_venta_descuento_no_negativo CHECK (descuento_total >= 0.00),
    CONSTRAINT chk_venta_impuesto_no_negativo CHECK (impuesto_total >= 0.00),
    CONSTRAINT chk_venta_total_no_negativo CHECK (total >= 0.00),
    CONSTRAINT chk_venta_coherencia_totales CHECK (
        total = subtotal - descuento_total + impuesto_total
    )
);

COMMENT ON TABLE venta IS 'Cabecera de transacciones de venta vinculada a usuario, cliente y método de pago.';

-- =============================================================================
-- 9. ENTIDAD: DETALLE_VENTA
-- Ítems individuales de productos asociados a cada venta.
-- Cumple RN-03 y RNF-07: cantidades mayores a cero e importes no negativos.
-- =============================================================================
CREATE TABLE IF NOT EXISTS detalle_venta (
    id_detalle_venta INTEGER GENERATED ALWAYS AS IDENTITY,
    id_venta INTEGER NOT NULL,
    id_producto INTEGER NOT NULL,
    cantidad INTEGER NOT NULL,
    precio_unitario NUMERIC(12,2) NOT NULL,
    descuento_linea NUMERIC(12,2) NOT NULL DEFAULT 0.00,
    subtotal NUMERIC(12,2) NOT NULL,
    creado_en TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_detalle_venta PRIMARY KEY (id_detalle_venta),
    CONSTRAINT fk_detalle_venta_venta FOREIGN KEY (id_venta)
        REFERENCES venta (id_venta) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_detalle_venta_producto FOREIGN KEY (id_producto)
        REFERENCES producto (id_producto) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT uq_detalle_venta_producto UNIQUE (id_venta, id_producto),
    CONSTRAINT chk_detalle_venta_cantidad_positiva CHECK (cantidad > 0),
    CONSTRAINT chk_detalle_venta_precio_no_negativo CHECK (precio_unitario >= 0.00),
    CONSTRAINT chk_detalle_venta_descuento_no_negativo CHECK (descuento_linea >= 0.00),
    CONSTRAINT chk_detalle_venta_subtotal_no_negativo CHECK (subtotal >= 0.00),
    CONSTRAINT chk_detalle_venta_coherencia_subtotal CHECK (
        subtotal = (cantidad * precio_unitario) - descuento_linea
    )
);

COMMENT ON TABLE detalle_venta IS 'Detalle de líneas de producto vendidas por cada transacción de venta.';

-- =============================================================================
-- 10. ENTIDAD: FACTURA
-- Comprobante formal emitido sobre una venta (relación 1:1 con VENTA).
-- =============================================================================
CREATE TABLE IF NOT EXISTS factura (
    id_factura INTEGER GENERATED ALWAYS AS IDENTITY,
    id_venta INTEGER NOT NULL,
    numero_factura VARCHAR(40) NOT NULL,
    fecha_emision TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    subtotal_gravado NUMERIC(12,2) NOT NULL DEFAULT 0.00,
    descuentos NUMERIC(12,2) NOT NULL DEFAULT 0.00,
    impuestos NUMERIC(12,2) NOT NULL DEFAULT 0.00,
    total_facturado NUMERIC(12,2) NOT NULL,
    estado_factura VARCHAR(20) NOT NULL DEFAULT 'EMITIDA',
    observaciones VARCHAR(255),
    creado_en TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_factura PRIMARY KEY (id_factura),
    CONSTRAINT uq_factura_id_venta UNIQUE (id_venta),
    CONSTRAINT uq_factura_numero UNIQUE (numero_factura),
    CONSTRAINT fk_factura_venta FOREIGN KEY (id_venta)
        REFERENCES venta (id_venta) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_factura_numero_no_vacio CHECK (char_length(btrim(numero_factura)) > 0),
    CONSTRAINT chk_factura_estado CHECK (estado_factura IN ('EMITIDA', 'ANULADA')),
    CONSTRAINT chk_factura_subtotal_no_negativo CHECK (subtotal_gravado >= 0.00),
    CONSTRAINT chk_factura_descuentos_no_negativos CHECK (descuentos >= 0.00),
    CONSTRAINT chk_factura_impuestos_no_negativos CHECK (impuestos >= 0.00),
    CONSTRAINT chk_factura_total_no_negativo CHECK (total_facturado >= 0.00),
    CONSTRAINT chk_factura_coherencia_total CHECK (
        total_facturado = subtotal_gravado - descuentos + impuestos
    )
);

COMMENT ON TABLE factura IS 'Comprobante de venta emitido con numeración única y relación 1:1 hacia venta.';

-- =============================================================================
-- 11. ENTIDAD: MOVIMIENTO_INVENTARIO
-- Kardex de trazabilidad de entradas, salidas y ajustes de stock.
-- Cumple RN-03 y RNF-07: cantidades positivas y stock resultante no negativo.
-- =============================================================================
CREATE TABLE IF NOT EXISTS movimiento_inventario (
    id_movimiento INTEGER GENERATED ALWAYS AS IDENTITY,
    id_producto INTEGER NOT NULL,
    id_usuario INTEGER NOT NULL,
    tipo_movimiento VARCHAR(20) NOT NULL,
    cantidad INTEGER NOT NULL,
    stock_anterior INTEGER NOT NULL,
    stock_resultante INTEGER NOT NULL,
    motivo VARCHAR(255) NOT NULL,
    referencia_documento VARCHAR(60),
    fecha_movimiento TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_movimiento_inventario PRIMARY KEY (id_movimiento),
    CONSTRAINT fk_movimiento_producto FOREIGN KEY (id_producto)
        REFERENCES producto (id_producto) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_movimiento_usuario FOREIGN KEY (id_usuario)
        REFERENCES usuario (id_usuario) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_movimiento_tipo CHECK (
        tipo_movimiento IN ('ENTRADA', 'SALIDA', 'AJUSTE')
    ),
    CONSTRAINT chk_movimiento_cantidad_positiva CHECK (cantidad > 0),
    CONSTRAINT chk_movimiento_stock_anterior_no_negativo CHECK (stock_anterior >= 0),
    CONSTRAINT chk_movimiento_stock_resultante_no_negativo CHECK (stock_resultante >= 0),
    CONSTRAINT chk_movimiento_motivo_no_vacio CHECK (char_length(btrim(motivo)) > 0),
    CONSTRAINT chk_movimiento_coherencia_stock CHECK (
        (tipo_movimiento = 'ENTRADA' AND stock_resultante = stock_anterior + cantidad)
        OR (tipo_movimiento = 'SALIDA' AND stock_resultante = stock_anterior - cantidad)
        OR (
            tipo_movimiento = 'AJUSTE'
            AND (
                stock_resultante = stock_anterior + cantidad
                OR stock_resultante = stock_anterior - cantidad
            )
        )
    )
);

COMMENT ON TABLE movimiento_inventario IS 'Registro histórico auditable de entradas, salidas y ajustes de inventario.';

-- =============================================================================
-- ÍNDICES DE RENDIMIENTO Y SOPORTE A LLAVES FORÁNEAS
-- =============================================================================
CREATE INDEX IF NOT EXISTS idx_usuario_id_rol ON usuario (id_rol);
CREATE INDEX IF NOT EXISTS idx_producto_id_categoria ON producto (id_categoria);
CREATE INDEX IF NOT EXISTS idx_producto_id_marca ON producto (id_marca);
CREATE INDEX IF NOT EXISTS idx_producto_nombre ON producto (nombre);
CREATE INDEX IF NOT EXISTS idx_venta_id_usuario ON venta (id_usuario);
CREATE INDEX IF NOT EXISTS idx_venta_id_cliente ON venta (id_cliente);
CREATE INDEX IF NOT EXISTS idx_venta_id_metodo_pago ON venta (id_metodo_pago);
CREATE INDEX IF NOT EXISTS idx_venta_fecha_venta ON venta (fecha_venta);
CREATE INDEX IF NOT EXISTS idx_detalle_venta_id_venta ON detalle_venta (id_venta);
CREATE INDEX IF NOT EXISTS idx_detalle_venta_id_producto ON detalle_venta (id_producto);
CREATE INDEX IF NOT EXISTS idx_factura_fecha_emision ON factura (fecha_emision);
CREATE INDEX IF NOT EXISTS idx_movimiento_id_producto ON movimiento_inventario (id_producto);
CREATE INDEX IF NOT EXISTS idx_movimiento_id_usuario ON movimiento_inventario (id_usuario);
CREATE INDEX IF NOT EXISTS idx_movimiento_fecha ON movimiento_inventario (fecha_movimiento);
CREATE INDEX IF NOT EXISTS idx_movimiento_tipo ON movimiento_inventario (tipo_movimiento);

COMMIT;

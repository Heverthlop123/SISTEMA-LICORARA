-- =============================================================================
-- SISTEMA DE GESTIÓN PARA UNA LICORERA (LA CAVA REAL)
-- Archivo: database/seed.sql
-- Motor objetivo: PostgreSQL 15+
-- Descripción: Datos iniciales idempotentes (roles base, métodos de pago,
--              categorías, marcas, productos base y cliente consumidor final).
-- Nota de seguridad (RNF-01): Este script NO incluye contraseñas en texto plano
--              ni credenciales estáticas de usuarios. El aprovisionamiento de
--              cuentas se realiza desde el backend con hashing Argon2id/Bcrypt.
-- =============================================================================

SET client_encoding = 'UTF8';

BEGIN;

-- =============================================================================
-- 1. ROLES BASE DEL SISTEMA (Issue #1)
-- =============================================================================
INSERT INTO rol (nombre, descripcion)
VALUES
    (
        'Administrador',
        'Gestión integral de usuarios, configuración del sistema, catálogo, inventario y reportes.'
    ),
    (
        'Vendedor/Cajero',
        'Registro de clientes, procesamiento de ventas en mostrador o domicilio y emisión de facturas.'
    ),
    (
        'Encargado de inventario',
        'Administración del catálogo de productos y registro de entradas, salidas y ajustes de stock.'
    ),
    (
        'Dueño de local',
        'Supervisión gerencial de ventas, rentabilidad, facturación histórica y auditoría de inventario.'
    )
ON CONFLICT (nombre) DO NOTHING;

-- =============================================================================
-- 2. MÉTODOS DE PAGO INICIALES (Issue #1)
-- =============================================================================
INSERT INTO metodo_pago (nombre, descripcion, requiere_referencia)
VALUES
    (
        'Efectivo',
        'Pago en moneda legal colombiana recibido directamente en caja o contraentrega.',
        FALSE
    ),
    (
        'Transferencia Nequi',
        'Pago digital inmediato a la billetera Nequi autorizada del establecimiento.',
        TRUE
    ),
    (
        'Transferencia Daviplata',
        'Pago digital mediante billetera móvil Daviplata con validación de comprobante.',
        TRUE
    ),
    (
        'Transferencia Bancaria',
        'Transferencia interbancaria o PSE verificada con número de referencia.',
        TRUE
    ),
    (
        'Tarjeta Débito',
        'Pago presencial mediante datáfono con tarjeta débito.',
        TRUE
    ),
    (
        'Tarjeta Crédito',
        'Pago presencial mediante datáfono con tarjeta de crédito.',
        TRUE
    )
ON CONFLICT (nombre) DO NOTHING;

-- =============================================================================
-- 3. CATEGORÍAS COMERCIALES INICIALES
-- =============================================================================
INSERT INTO categoria (nombre, descripcion, requiere_mayoria_edad)
VALUES
    (
        'Whisky',
        'Whiskies escoceses, irlandeses, americanos y reservas premium.',
        TRUE
    ),
    (
        'Vinos y Espumosos',
        'Vinos tintos, blancos, rosados y espumosos nacionales e importados.',
        TRUE
    ),
    (
        'Cervezas',
        'Cervezas nacionales, importadas y artesanales en lata o botella.',
        TRUE
    ),
    (
        'Aguardiente',
        'Aguardientes tradicionales y sin azúcar en distintas presentaciones.',
        TRUE
    ),
    (
        'Ron',
        'Rones añejos, tradicionales y reservas especiales.',
        TRUE
    ),
    (
        'Tequila y Otros Destilados',
        'Tequilas, ginebras, vodkas y licores de especialidad.',
        TRUE
    ),
    (
        'Mezcladores e Insumos',
        'Sodas, aguas tónicas, gaseosas, hielo y accesorios libres de alcohol.',
        FALSE
    )
ON CONFLICT (nombre) DO NOTHING;

-- =============================================================================
-- 4. MARCAS INICIALES DEL CATÁLOGO
-- =============================================================================
INSERT INTO marca (nombre, pais_origen, descripcion)
VALUES
    ('Buchanan''s', 'Escocia', 'Casa productora de whisky escocés blended premium.'),
    ('Old Parr', 'Escocia', 'Whisky escocés blended de tradición en el mercado colombiano.'),
    ('Casillero del Diablo', 'Chile', 'Línea reconocida de vinos de Viña Concha y Toro.'),
    ('Club Colombia', 'Colombia', 'Cerveza lager premium producida por Bavaria.'),
    ('Corona', 'México', 'Cerveza tipo pilsner clara de distribución internacional.'),
    ('Aguardiente Nariño', 'Colombia', 'Aguardiente regional emblemático del sur de Colombia.'),
    ('Aguardiente Antioqueño', 'Colombia', 'Aguardiente elaborado por la Fábrica de Licores de Antioquia.'),
    ('Ron Viejo de Caldas', 'Colombia', 'Ron añejado producido por la Industria Licorera de Caldas.'),
    ('Schweppes', 'Reino Unido', 'Línea de aguas tónicas y mezcladores para coctelería.')
ON CONFLICT (nombre) DO NOTHING;

-- =============================================================================
-- 5. PRODUCTOS BASE DEL CATÁLOGO
-- Nota: stock_actual inicia en 0 para garantizar que toda existencia ingrese
-- de forma trazable mediante registros en movimiento_inventario (RN-03).
-- =============================================================================
INSERT INTO producto (
    id_categoria,
    id_marca,
    codigo_sku,
    codigo_barras,
    nombre,
    presentacion,
    volumen_ml,
    grado_alcoholico,
    precio_compra,
    precio_venta,
    stock_actual,
    stock_minimo
)
VALUES
    (
        (SELECT id_categoria FROM categoria WHERE nombre = 'Whisky'),
        (SELECT id_marca FROM marca WHERE nombre = 'Buchanan''s'),
        'WHI-BUC-750',
        '5000281015248',
        'Whisky Buchanan''s Deluxe 12 Años',
        'Botella 750 ml',
        750,
        40.00,
        135000.00,
        175000.00,
        0,
        4
    ),
    (
        (SELECT id_categoria FROM categoria WHERE nombre = 'Whisky'),
        (SELECT id_marca FROM marca WHERE nombre = 'Old Parr'),
        'WHI-OLP-750',
        '5000281020358',
        'Whisky Old Parr 12 Años',
        'Botella 750 ml',
        750,
        40.00,
        125000.00,
        162000.00,
        0,
        4
    ),
    (
        (SELECT id_categoria FROM categoria WHERE nombre = 'Vinos y Espumosos'),
        (SELECT id_marca FROM marca WHERE nombre = 'Casillero del Diablo'),
        'VIN-CDD-CAB-750',
        '7804320985619',
        'Vino Tinto Casillero del Diablo Cabernet Sauvignon',
        'Botella 750 ml',
        750,
        13.50,
        42000.00,
        58000.00,
        0,
        6
    ),
    (
        (SELECT id_categoria FROM categoria WHERE nombre = 'Cervezas'),
        (SELECT id_marca FROM marca WHERE nombre = 'Club Colombia'),
        'CER-CLC-DOR-330',
        '7702004003509',
        'Cerveza Club Colombia Dorada',
        'Lata 330 ml',
        330,
        4.70,
        3200.00,
        4800.00,
        0,
        24
    ),
    (
        (SELECT id_categoria FROM categoria WHERE nombre = 'Cervezas'),
        (SELECT id_marca FROM marca WHERE nombre = 'Corona'),
        'CER-COR-EXT-355',
        '7501064191350',
        'Cerveza Corona Extra',
        'Botella 355 ml',
        355,
        4.50,
        4800.00,
        7000.00,
        0,
        24
    ),
    (
        (SELECT id_categoria FROM categoria WHERE nombre = 'Aguardiente'),
        (SELECT id_marca FROM marca WHERE nombre = 'Aguardiente Nariño'),
        'AGU-NAR-SA-750',
        '7707231020112',
        'Aguardiente Nariño Sin Azúcar',
        'Botella 750 ml',
        750,
        29.00,
        34000.00,
        46000.00,
        0,
        10
    ),
    (
        (SELECT id_categoria FROM categoria WHERE nombre = 'Ron'),
        (SELECT id_marca FROM marca WHERE nombre = 'Ron Viejo de Caldas'),
        'RON-RVC-TRA-750',
        '7702168211109',
        'Ron Viejo de Caldas Tradicional 3 Años',
        'Botella 750 ml',
        750,
        35.00,
        39000.00,
        53000.00,
        0,
        8
    ),
    (
        (SELECT id_categoria FROM categoria WHERE nombre = 'Mezcladores e Insumos'),
        (SELECT id_marca FROM marca WHERE nombre = 'Schweppes'),
        'MEZ-SCH-TON-300',
        '7702535011423',
        'Agua Tónica Schweppes Original',
        'Botella 300 ml',
        300,
        0.00,
        2800.00,
        4500.00,
        0,
        12
    )
ON CONFLICT (codigo_sku) DO NOTHING;

-- =============================================================================
-- 6. CLIENTE BASE DE MOSTRADOR
-- Estándar para ventas presenciales a mayores de edad que no solicitan
-- comprobante nominal.
-- =============================================================================
INSERT INTO cliente (
    tipo_documento,
    numero_documento,
    nombre_completo,
    direccion,
    mayor_edad_verificado
)
VALUES (
    'CC',
    '222222222222',
    'Consumidor Final',
    'Mostrador Principal - Mocoa, Putumayo',
    TRUE
)
ON CONFLICT (numero_documento) DO NOTHING;

COMMIT;

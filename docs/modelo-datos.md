# Modelo de Datos y Diccionario de Entidades (DER)

**Proyecto:** Sistema de Gestión para una Licorera (*La Cava Real*)  
**Motor de Base de Datos:** PostgreSQL 15+  
**Scripts asociados:** [`database/schema.sql`](../database/schema.sql) · [`database/seed.sql`](../database/seed.sql)

---

## 1. Visión general de diseño físico

El esquema relacional implementa las **11 entidades del Diagrama Entidad-Relación (DER)** bajo estándares estrictos de **PostgreSQL 15+**:

- **Llaves primarias sustitutas:** `INTEGER GENERATED ALWAYS AS IDENTITY` en las 11 tablas para garantizar secuencias controladas exclusivamente por el motor.
- **Marcas de tiempo con zona horaria:** `TIMESTAMPTZ` (`TIMESTAMP WITH TIME ZONE`) con valor por defecto `CURRENT_TIMESTAMP` para trazabilidad cronológica exacta.
- **Precisión monetaria:** `NUMERIC(12,2)` en precios, subtotales, descuentos, impuestos y totales, evitando errores de redondeo de punto flotante.
- **Integridad referencial:** Llaves foráneas explícitas con política `ON UPDATE CASCADE ON DELETE RESTRICT`, impidiendo el borrado físico accidental de registros maestros que posean historial transaccional o de inventario (`RNF-07`).

---

## 2. Diagrama Entidad-Relación (DER)

```mermaid
erDiagram
    ROL ||--o{ USUARIO : "asigna"
    CATEGORIA ||--o{ PRODUCTO : "clasifica"
    MARCA ||--o{ PRODUCTO : "identifica"
    USUARIO ||--o{ VENTA : "registra"
    CLIENTE |o--o{ VENTA : "realiza"
    METODO_PAGO ||--o{ VENTA : "paga_con"
    VENTA ||--|{ DETALLE_VENTA : "contiene"
    PRODUCTO ||--o{ DETALLE_VENTA : "se_vende_en"
    VENTA ||--o| FACTURA : "respalda"
    PRODUCTO ||--o{ MOVIMIENTO_INVENTARIO : "afecta_stock"
    USUARIO ||--o{ MOVIMIENTO_INVENTARIO : "ejecuta"

    ROL {
        integer id_rol PK
        varchar nombre UK
        varchar descripcion
        boolean activo
        timestamptz creado_en
        timestamptz actualizado_en
    }

    USUARIO {
        integer id_usuario PK
        integer id_rol FK
        varchar nombre_completo
        varchar username UK
        varchar correo UK
        varchar password_hash
        varchar telefono
        boolean activo
        timestamptz ultimo_acceso
        timestamptz creado_en
        timestamptz actualizado_en
    }

    CATEGORIA {
        integer id_categoria PK
        varchar nombre UK
        varchar descripcion
        boolean requiere_mayoria_edad
        boolean activo
        timestamptz creado_en
        timestamptz actualizado_en
    }

    MARCA {
        integer id_marca PK
        varchar nombre UK
        varchar pais_origen
        varchar descripcion
        boolean activo
        timestamptz creado_en
        timestamptz actualizado_en
    }

    PRODUCTO {
        integer id_producto PK
        integer id_categoria FK
        integer id_marca FK
        varchar codigo_sku UK
        varchar codigo_barras UK
        varchar nombre
        varchar presentacion
        integer volumen_ml
        numeric grado_alcoholico
        numeric precio_compra
        numeric precio_venta
        integer stock_actual
        integer stock_minimo
        boolean activo
        timestamptz creado_en
        timestamptz actualizado_en
    }

    CLIENTE {
        integer id_cliente PK
        varchar tipo_documento
        varchar numero_documento UK
        varchar nombre_completo
        varchar telefono
        varchar correo
        varchar direccion
        date fecha_nacimiento
        boolean mayor_edad_verificado
        boolean activo
        timestamptz creado_en
        timestamptz actualizado_en
    }

    METODO_PAGO {
        integer id_metodo_pago PK
        varchar nombre UK
        varchar descripcion
        boolean requiere_referencia
        boolean activo
        timestamptz creado_en
        timestamptz actualizado_en
    }

    VENTA {
        integer id_venta PK
        varchar codigo_venta UK
        integer id_usuario FK
        integer id_cliente FK
        integer id_metodo_pago FK
        timestamptz fecha_venta
        varchar tipo_entrega
        numeric subtotal
        numeric descuento_total
        numeric impuesto_total
        numeric total
        varchar referencia_pago
        varchar estado
        varchar observaciones
        timestamptz creado_en
        timestamptz actualizado_en
    }

    DETALLE_VENTA {
        integer id_detalle_venta PK
        integer id_venta FK
        integer id_producto FK
        integer cantidad
        numeric precio_unitario
        numeric descuento_linea
        numeric subtotal
        timestamptz creado_en
    }

    FACTURA {
        integer id_factura PK
        integer id_venta FK
        varchar numero_factura UK
        timestamptz fecha_emision
        numeric subtotal_gravado
        numeric descuentos
        numeric impuestos
        numeric total_facturado
        varchar estado_factura
        varchar observaciones
        timestamptz creado_en
    }

    MOVIMIENTO_INVENTARIO {
        integer id_movimiento PK
        integer id_producto FK
        integer id_usuario FK
        varchar tipo_movimiento
        integer cantidad
        integer stock_anterior
        integer stock_resultante
        varchar motivo
        varchar referencia_documento
        timestamptz fecha_movimiento
    }
```

---

## 3. Relaciones clave del DER

| Relación | Cardinalidad | Llave Foránea (`FK`) | Política Referencial | Propósito en el negocio |
| :--- | :---: | :--- | :--- | :--- |
| `ROL` → `USUARIO` | `1 : N` | `usuario.id_rol` → `rol.id_rol` | `ON UPDATE CASCADE ON DELETE RESTRICT` | Asigna el perfil de permisos a cada cuenta interna. |
| `CATEGORIA` → `PRODUCTO` | `1 : N` | `producto.id_categoria` → `categoria.id_categoria` | `ON UPDATE CASCADE ON DELETE RESTRICT` | Clasifica cada artículo por familia comercial. |
| `MARCA` → `PRODUCTO` | `1 : N` | `producto.id_marca` → `marca.id_marca` | `ON UPDATE CASCADE ON DELETE RESTRICT` | Vincula cada producto con su casa fabricante. |
| `USUARIO` → `VENTA` | `1 : N` | `venta.id_usuario` → `usuario.id_usuario` | `ON UPDATE CASCADE ON DELETE RESTRICT` | Identifica al cajero/vendedor responsable de la operación. |
| `CLIENTE` → `VENTA` | `0..1 : N` | `venta.id_cliente` → `cliente.id_cliente` | `ON UPDATE CASCADE ON DELETE RESTRICT` | Asocia al comprador registrado o cliente *Consumidor Final*. |
| `METODO_PAGO` → `VENTA` | `1 : N` | `venta.id_metodo_pago` → `metodo_pago.id_metodo_pago` | `ON UPDATE CASCADE ON DELETE RESTRICT` | Registra el medio de pago utilizado en la transacción. |
| `VENTA` → `DETALLE_VENTA` | `1 : N` | `detalle_venta.id_venta` → `venta.id_venta` | `ON UPDATE CASCADE ON DELETE RESTRICT` | Desglosa las líneas de productos incluidas en una venta. |
| `PRODUCTO` → `DETALLE_VENTA` | `1 : N` | `detalle_venta.id_producto` → `producto.id_producto` | `ON UPDATE CASCADE ON DELETE RESTRICT` | Referencia el artículo vendido junto con su precio histórico. |
| `VENTA` → `FACTURA` | `1 : 0..1` | `factura.id_venta` (`UNIQUE`) → `venta.id_venta` | `ON UPDATE CASCADE ON DELETE RESTRICT` | Garantiza a lo sumo una factura emitida por cada venta. |
| `PRODUCTO` → `MOVIMIENTO_INVENTARIO` | `1 : N` | `movimiento_inventario.id_producto` → `producto.id_producto` | `ON UPDATE CASCADE ON DELETE RESTRICT` | Registra el kardex histórico de entradas, salidas y ajustes. |
| `USUARIO` → `MOVIMIENTO_INVENTARIO` | `1 : N` | `movimiento_inventario.id_usuario` → `usuario.id_usuario` | `ON UPDATE CASCADE ON DELETE RESTRICT` | Audita qué usuario ejecutó cada alteración de inventario. |

---

## 4. Diccionario de las 11 entidades

### 4.1. `rol` (`ROL`)
Almacena los perfiles de autorización del sistema (*Administrador*, *Vendedor/Cajero*, *Encargado de inventario*, *Dueño de local*).

| Columna | Tipo PostgreSQL | Nulo | Por defecto | Restricciones | Descripción |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `id_rol` | `INTEGER` | No | `IDENTITY` | `PK` | Identificador único del rol. |
| `nombre` | `VARCHAR(60)` | No | — | `UNIQUE`, `CHECK` no vacío | Nombre del perfil de acceso. |
| `descripcion` | `VARCHAR(255)` | Sí | `NULL` | — | Alcance funcional del rol. |
| `activo` | `BOOLEAN` | No | `TRUE` | — | Estado lógico del rol. |
| `creado_en` | `TIMESTAMPTZ` | No | `CURRENT_TIMESTAMP` | — | Fecha de creación. |
| `actualizado_en` | `TIMESTAMPTZ` | No | `CURRENT_TIMESTAMP` | — | Fecha de última actualización. |

### 4.2. `usuario` (`USUARIO`)
Gestiona las cuentas del personal interno de la licorera.

| Columna | Tipo PostgreSQL | Nulo | Por defecto | Restricciones | Descripción |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `id_usuario` | `INTEGER` | No | `IDENTITY` | `PK` | Identificador único del usuario. |
| `id_rol` | `INTEGER` | No | — | `FK -> rol(id_rol)` | Rol asignado al usuario. |
| `nombre_completo` | `VARCHAR(120)` | No | — | `CHECK` no vacío | Nombre y apellidos del funcionario. |
| `username` | `VARCHAR(50)` | No | — | `UNIQUE`, `CHECK >= 3` | Nombre de usuario para inicio de sesión. |
| `correo` | `VARCHAR(120)` | No | — | `UNIQUE`, `CHECK '@'` | Correo electrónico institucional o laboral. |
| `password_hash` | `VARCHAR(255)` | No | — | `CHECK >= 20` | Hash criptográfico de contraseña (`RNF-01`). |
| `telefono` | `VARCHAR(25)` | Sí | `NULL` | — | Teléfono de contacto. |
| `activo` | `BOOLEAN` | No | `TRUE` | — | Habilitación de acceso al sistema. |
| `ultimo_acceso` | `TIMESTAMPTZ` | Sí | `NULL` | — | Marca temporal de última autenticación exitosa. |
| `creado_en` | `TIMESTAMPTZ` | No | `CURRENT_TIMESTAMP` | — | Fecha de registro. |
| `actualizado_en` | `TIMESTAMPTZ` | No | `CURRENT_TIMESTAMP` | — | Fecha de última modificación. |

### 4.3. `categoria` (`CATEGORIA`)
Clasifica comercialmente los artículos del catálogo.

| Columna | Tipo PostgreSQL | Nulo | Por defecto | Restricciones | Descripción |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `id_categoria` | `INTEGER` | No | `IDENTITY` | `PK` | Identificador único de categoría. |
| `nombre` | `VARCHAR(80)` | No | — | `UNIQUE`, `CHECK` no vacío | Nombre de la categoría (ej. *Whisky*, *Vinos y Espumosos*). |
| `descripcion` | `VARCHAR(255)` | Sí | `NULL` | — | Detalle de los productos agrupados. |
| `requiere_mayoria_edad` | `BOOLEAN` | No | `TRUE` | — | Indica si aplica restricción legal de mayoría de edad (18+). |
| `activo` | `BOOLEAN` | No | `TRUE` | — | Estado lógico del registro. |
| `creado_en` | `TIMESTAMPTZ` | No | `CURRENT_TIMESTAMP` | — | Fecha de creación. |
| `actualizado_en` | `TIMESTAMPTZ` | No | `CURRENT_TIMESTAMP` | — | Fecha de actualización. |

### 4.4. `marca` (`MARCA`)
Registra las casas productoras o marcas de los artículos.

| Columna | Tipo PostgreSQL | Nulo | Por defecto | Restricciones | Descripción |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `id_marca` | `INTEGER` | No | `IDENTITY` | `PK` | Identificador único de marca. |
| `nombre` | `VARCHAR(80)` | No | — | `UNIQUE`, `CHECK` no vacío | Nombre comercial de la marca. |
| `pais_origen` | `VARCHAR(60)` | Sí | `NULL` | — | País de procedencia de la marca. |
| `descripcion` | `VARCHAR(255)` | Sí | `NULL` | — | Reseña opcional de la casa productora. |
| `activo` | `BOOLEAN` | No | `TRUE` | — | Estado lógico del registro. |
| `creado_en` | `TIMESTAMPTZ` | No | `CURRENT_TIMESTAMP` | — | Fecha de creación. |
| `actualizado_en` | `TIMESTAMPTZ` | No | `CURRENT_TIMESTAMP` | — | Fecha de actualización. |

### 4.5. `producto` (`PRODUCTO`)
Catálogo maestro de productos comercializados y control de inventario disponible.

| Columna | Tipo PostgreSQL | Nulo | Por defecto | Restricciones | Descripción |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `id_producto` | `INTEGER` | No | `IDENTITY` | `PK` | Identificador único del producto. |
| `id_categoria` | `INTEGER` | No | — | `FK -> categoria(id_categoria)` | Categoría del producto. |
| `id_marca` | `INTEGER` | No | — | `FK -> marca(id_marca)` | Marca comercial del producto. |
| `codigo_sku` | `VARCHAR(40)` | No | — | `UNIQUE`, `CHECK` no vacío | Código interno de referencia (SKU). |
| `codigo_barras` | `VARCHAR(50)` | Sí | `NULL` | `UNIQUE` | Código EAN/UPC para lector óptico. |
| `nombre` | `VARCHAR(150)` | No | — | `CHECK` no vacío | Nombre descriptivo del artículo. |
| `presentacion` | `VARCHAR(60)` | No | — | `CHECK` no vacía | Formato de envase (ej. *Botella 750 ml*, *Lata 330 ml*). |
| `volumen_ml` | `INTEGER` | Sí | `NULL` | `CHECK > 0` | Contenido neto en mililitros. |
| `grado_alcoholico` | `NUMERIC(5,2)` | Sí | `NULL` | `CHECK 0..100` | Porcentaje de alcohol por volumen (`% Vol.`). |
| `precio_compra` | `NUMERIC(12,2)` | No | `0.00` | `CHECK >= 0.00` | Costo unitario de adquisición en COP. |
| `precio_venta` | `NUMERIC(12,2)` | No | — | `CHECK > 0.00` | Precio unitario de venta al público en COP. |
| `stock_actual` | `INTEGER` | No | `0` | `CHECK >= 0` | Unidades físicas disponibles (`RN-03`, `RNF-07`). |
| `stock_minimo` | `INTEGER` | No | `5` | `CHECK >= 0` | Umbral mínimo para alerta de reposición (`RN-03`). |
| `activo` | `BOOLEAN` | No | `TRUE` | — | Disponibilidad comercial del producto. |
| `creado_en` | `TIMESTAMPTZ` | No | `CURRENT_TIMESTAMP` | — | Fecha de creación. |
| `actualizado_en` | `TIMESTAMPTZ` | No | `CURRENT_TIMESTAMP` | — | Fecha de actualización. |

### 4.6. `cliente` (`CLIENTE`)
Almacena los datos de identificación y entrega de compradores mayores de edad.

| Columna | Tipo PostgreSQL | Nulo | Por defecto | Restricciones | Descripción |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `id_cliente` | `INTEGER` | No | `IDENTITY` | `PK` | Identificador único del cliente. |
| `tipo_documento` | `VARCHAR(10)` | No | `'CC'` | `CHECK IN ('CC','CE','NIT','PAS','PPT')` | Tipo de documento válido para mayores de edad/empresas. |
| `numero_documento` | `VARCHAR(30)` | No | — | `UNIQUE`, `CHECK` no vacío | Número de identificación tributaria o personal. |
| `nombre_completo` | `VARCHAR(150)` | No | — | `CHECK` no vacío | Nombre completo o razón social. |
| `telefono` | `VARCHAR(25)` | Sí | `NULL` | — | Teléfono de contacto o WhatsApp para domicilios. |
| `correo` | `VARCHAR(120)` | Sí | `NULL` | `CHECK '@'` | Correo para envío de comprobantes. |
| `direccion` | `VARCHAR(200)` | Sí | `NULL` | — | Dirección de entrega en Mocoa u otra ubicación. |
| `fecha_nacimiento` | `DATE` | Sí | `NULL` | `CHECK >= 1900-01-01` | Fecha de nacimiento cuando se registra formalmente. |
| `mayor_edad_verificado` | `BOOLEAN` | No | `TRUE` | `CHECK = TRUE` | Confirmación obligatoria de mayoría de edad (Ley 124 de 1994). |
| `activo` | `BOOLEAN` | No | `TRUE` | — | Estado lógico del cliente. |
| `creado_en` | `TIMESTAMPTZ` | No | `CURRENT_TIMESTAMP` | — | Fecha de creación. |
| `actualizado_en` | `TIMESTAMPTZ` | No | `CURRENT_TIMESTAMP` | — | Fecha de actualización. |

### 4.7. `metodo_pago` (`METODO_PAGO`)
Define los medios de pago habilitados en el establecimiento.

| Columna | Tipo PostgreSQL | Nulo | Por defecto | Restricciones | Descripción |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `id_metodo_pago` | `INTEGER` | No | `IDENTITY` | `PK` | Identificador único del método de pago. |
| `nombre` | `VARCHAR(60)` | No | — | `UNIQUE`, `CHECK` no vacío | Nombre del medio (ej. *Efectivo*, *Transferencia Nequi*). |
| `descripcion` | `VARCHAR(255)` | Sí | `NULL` | — | Instrucciones o alcance operativo del medio. |
| `requiere_referencia` | `BOOLEAN` | No | `FALSE` | — | Indica si exige número de aprobación o comprobante digital. |
| `activo` | `BOOLEAN` | No | `TRUE` | — | Estado lógico del medio de pago. |
| `creado_en` | `TIMESTAMPTZ` | No | `CURRENT_TIMESTAMP` | — | Fecha de creación. |
| `actualizado_en` | `TIMESTAMPTZ` | No | `CURRENT_TIMESTAMP` | — | Fecha de actualización. |

### 4.8. `venta` (`VENTA`)
Cabecera de cada transacción comercial en mostrador o domicilio.

| Columna | Tipo PostgreSQL | Nulo | Por defecto | Restricciones | Descripción |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `id_venta` | `INTEGER` | No | `IDENTITY` | `PK` | Identificador único de la venta. |
| `codigo_venta` | `VARCHAR(30)` | No | — | `UNIQUE`, `CHECK` no vacío | Consecutivo interno legible (ej. `VEN-2026-0001`). |
| `id_usuario` | `INTEGER` | No | — | `FK -> usuario(id_usuario)` | Usuario cajero/vendedor que registró la venta. |
| `id_cliente` | `INTEGER` | Sí | `NULL` | `FK -> cliente(id_cliente)` | Cliente asociado (o referencia a *Consumidor Final*). |
| `id_metodo_pago` | `INTEGER` | No | — | `FK -> metodo_pago(id_metodo_pago)` | Forma de pago aplicada. |
| `fecha_venta` | `TIMESTAMPTZ` | No | `CURRENT_TIMESTAMP` | — | Fecha y hora exacta de la operación. |
| `tipo_entrega` | `VARCHAR(20)` | No | `'MOSTRADOR'` | `CHECK IN ('MOSTRADOR','DOMICILIO')` | Modalidad de atención del pedido. |
| `subtotal` | `NUMERIC(12,2)` | No | `0.00` | `CHECK >= 0.00` | Suma de importes antes de descuentos globales e impuestos. |
| `descuento_total` | `NUMERIC(12,2)` | No | `0.00` | `CHECK >= 0.00` | Valor total descontado sobre la venta. |
| `impuesto_total` | `NUMERIC(12,2)` | No | `0.00` | `CHECK >= 0.00` | Impuestos aplicables (IVA / impuesto al consumo). |
| `total` | `NUMERIC(12,2)` | No | `0.00` | `CHECK >= 0.00`, coherencia | Total neto cobrado (`subtotal - descuento_total + impuesto_total`). |
| `referencia_pago` | `VARCHAR(80)` | Sí | `NULL` | — | Código de comprobante para pagos electrónicos. |
| `estado` | `VARCHAR(20)` | No | `'COMPLETADA'` | `CHECK IN ('PENDIENTE','COMPLETADA','ANULADA')` | Estado transaccional de la venta. |
| `observaciones` | `VARCHAR(255)` | Sí | `NULL` | — | Notas operativas o indicaciones de domicilio. |
| `creado_en` | `TIMESTAMPTZ` | No | `CURRENT_TIMESTAMP` | — | Fecha de creación. |
| `actualizado_en` | `TIMESTAMPTZ` | No | `CURRENT_TIMESTAMP` | — | Fecha de actualización. |

### 4.9. `detalle_venta` (`DETALLE_VENTA`)
Líneas individuales de productos vendidos dentro de cada transacción.

| Columna | Tipo PostgreSQL | Nulo | Por defecto | Restricciones | Descripción |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `id_detalle_venta` | `INTEGER` | No | `IDENTITY` | `PK` | Identificador único del renglón de detalle. |
| `id_venta` | `INTEGER` | No | — | `FK -> venta(id_venta)` | Venta a la que pertenece la línea (`UNIQUE` compuesta). |
| `id_producto` | `INTEGER` | No | — | `FK -> producto(id_producto)` | Producto comercializado (`UNIQUE` compuesta con `id_venta`). |
| `cantidad` | `INTEGER` | No | — | `CHECK > 0` | Unidades vendidas del producto (`RN-03`, `RNF-07`). |
| `precio_unitario` | `NUMERIC(12,2)` | No | — | `CHECK >= 0.00` | Precio unitario aplicado en el momento de la venta. |
| `descuento_linea` | `NUMERIC(12,2)` | No | `0.00` | `CHECK >= 0.00` | Descuento específico otorgado a la línea. |
| `subtotal` | `NUMERIC(12,2)` | No | — | `CHECK >= 0.00`, coherencia | Resultado exacto de `(cantidad * precio_unitario) - descuento_linea`. |
| `creado_en` | `TIMESTAMPTZ` | No | `CURRENT_TIMESTAMP` | — | Fecha de creación del detalle. |

### 4.10. `factura` (`FACTURA`)
Comprobante formal emitido sobre una venta con cardinalidad `1:1`.

| Columna | Tipo PostgreSQL | Nulo | Por defecto | Restricciones | Descripción |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `id_factura` | `INTEGER` | No | `IDENTITY` | `PK` | Identificador único de la factura. |
| `id_venta` | `INTEGER` | No | — | `UNIQUE`, `FK -> venta(id_venta)` | Venta respaldada (relación estricta `1:1`). |
| `numero_factura` | `VARCHAR(40)` | No | — | `UNIQUE`, `CHECK` no vacío | Número consecutivo único del comprobante. |
| `fecha_emision` | `TIMESTAMPTZ` | No | `CURRENT_TIMESTAMP` | — | Fecha y hora exacta de expedición. |
| `subtotal_gravado` | `NUMERIC(12,2)` | No | `0.00` | `CHECK >= 0.00` | Base antes de descuentos e impuestos. |
| `descuentos` | `NUMERIC(12,2)` | No | `0.00` | `CHECK >= 0.00` | Descuentos reflejados en el comprobante. |
| `impuestos` | `NUMERIC(12,2)` | No | `0.00` | `CHECK >= 0.00` | Total de impuestos liquidados. |
| `total_facturado` | `NUMERIC(12,2)` | No | — | `CHECK >= 0.00`, coherencia | Valor final (`subtotal_gravado - descuentos + impuestos`). |
| `estado_factura` | `VARCHAR(20)` | No | `'EMITIDA'` | `CHECK IN ('EMITIDA','ANULADA')` | Vigencia legal/operativa del comprobante. |
| `observaciones` | `VARCHAR(255)` | Sí | `NULL` | — | Leyendas o notas de anulación. |
| `creado_en` | `TIMESTAMPTZ` | No | `CURRENT_TIMESTAMP` | — | Fecha de registro. |

### 4.11. `movimiento_inventario` (`MOVIMIENTO_INVENTARIO`)
Kardex inmutable para auditoría de entradas, salidas y ajustes físicos de existencias.

| Columna | Tipo PostgreSQL | Nulo | Por defecto | Restricciones | Descripción |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `id_movimiento` | `INTEGER` | No | `IDENTITY` | `PK` | Identificador único del movimiento. |
| `id_producto` | `INTEGER` | No | — | `FK -> producto(id_producto)` | Producto cuyo inventario fue afectado. |
| `id_usuario` | `INTEGER` | No | — | `FK -> usuario(id_usuario)` | Usuario responsable de ejecutar el movimiento. |
| `tipo_movimiento` | `VARCHAR(20)` | No | — | `CHECK IN ('ENTRADA','SALIDA','AJUSTE')` | Naturaleza de la operación sobre el inventario. |
| `cantidad` | `INTEGER` | No | — | `CHECK > 0` | Magnitud en unidades del movimiento (`RN-03`). |
| `stock_anterior` | `INTEGER` | No | — | `CHECK >= 0` | Existencias previas antes de aplicar el movimiento. |
| `stock_resultante` | `INTEGER` | No | — | `CHECK >= 0`, coherencia | Existencias posteriores válidas y nunca negativas (`RN-03`). |
| `motivo` | `VARCHAR(255)` | No | — | `CHECK` no vacío | Justificación operativa (compra a proveedor, venta, arqueo, rotura). |
| `referencia_documento` | `VARCHAR(60)` | Sí | `NULL` | — | Código de factura de compra, venta o acta asociada. |
| `fecha_movimiento` | `TIMESTAMPTZ` | No | `CURRENT_TIMESTAMP` | — | Marca temporal exacta del movimiento. |

---

## 5. Trazabilidad de Reglas de Negocio (`RN`) y Requisitos No Funcionales (`RNF`)

| Código | Descripción del requisito / regla | Mecanismo implementado en Base de Datos y Repositorio |
| :--- | :--- | :--- |
| **`RNF-01`** | **Seguridad de acceso y protección de credenciales:** prohibición absoluta de almacenar o versionar contraseñas en texto plano. | • Columna `usuario.password_hash` con restricción `chk_usuario_password_hash_longitud`.<br>• Ausencia total de contraseñas o credenciales en [`database/seed.sql`](../database/seed.sql) y en la documentación.<br>• Exclusión de archivos `.env` y llaves privadas en [`.gitignore`](../.gitignore).<br>• Segregación de permisos mediante los 4 perfiles precargados en `rol`. |
| **`RNF-07`** | **Integridad referencial y consistencia transaccional:** garantía de relaciones válidas, exactitud numérica y ausencia de registros huérfanos. | • Llaves primarias `GENERATED ALWAYS AS IDENTITY` en las 11 entidades.<br>• 11 llaves foráneas explícitas con `ON UPDATE CASCADE ON DELETE RESTRICT`.<br>• Uso de `NUMERIC(12,2)` para importes monetarios y restricciones `CHECK` de cuadre aritmético en `venta`, `detalle_venta` y `factura`. |
| **`RN-03`** | **Control estricto de inventario y cantidades no negativas:** ningún producto ni movimiento puede reflejar existencias menores que cero ni cantidades nulas/negativas. | • `producto`: `stock_actual >= 0` y `stock_minimo >= 0`.<br>• `detalle_venta`: `cantidad > 0`.<br>• `movimiento_inventario`: `cantidad > 0`, `stock_anterior >= 0`, `stock_resultante >= 0` y `chk_movimiento_coherencia_stock` que impide salidas superiores al stock disponible. |
| **Normativa 18+** | **Venta exclusiva de bebidas alcohólicas a mayores de edad (Ley 124 de 1994):** control en registro de clientes y catálogo. | • `cliente.tipo_documento` restringido a documentos de adultos/personas jurídicas (`CC`, `CE`, `NIT`, `PAS`, `PPT`), excluyendo tarjeta de identidad de menores.<br>• `cliente.mayor_edad_verificado` obligatorio en `TRUE`.<br>• `categoria.requiere_mayoria_edad` para distinguir licores de mezcladores sin alcohol. |

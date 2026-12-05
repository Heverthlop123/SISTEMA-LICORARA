# Base de Datos – Sistema de Gestión para una Licorera (*La Cava Real*)

Este directorio contiene la implementación física del modelo relacional en **PostgreSQL (versión 15 o superior)** correspondiente a las **11 entidades del DER** definidas en la **Issue #1**.

## Contenido del directorio

| Archivo | Descripción |
| :--- | :--- |
| [`schema.sql`](./schema.sql) | Script DDL estándar de PostgreSQL 15+ con las 11 tablas, llaves primarias (`GENERATED ALWAYS AS IDENTITY`), llaves foráneas, restricciones `UNIQUE` y `CHECK` (`RN-03`, `RNF-01`, `RNF-07`), comentarios de catálogo e índices. |
| [`seed.sql`](./seed.sql) | Script DML idempotente (`INSERT ... ON CONFLICT DO NOTHING`) con los 4 roles iniciales, 6 métodos de pago, categorías, marcas, productos base y cliente *Consumidor Final*. |
| [`README.md`](./README.md) | Guía paso a paso de creación, carga, verificación y pruebas de integridad en PostgreSQL. |

---

## Requisitos previos

- **PostgreSQL 15+** instalado y en ejecución.
- Cliente de consola **`psql`** en el `PATH` del sistema (o herramienta gráfica como **pgAdmin 4** / **DBeaver**).

> **Seguridad (`RNF-01`):** Ningún script de este directorio contiene contraseñas en texto plano ni credenciales estáticas. Al conectarse mediante `psql`, el motor solicitará la contraseña del rol de PostgreSQL de forma interactiva (o a través de variables de entorno locales no versionadas).

---

## Guía paso a paso de despliegue (entorno limpio)

Ejecute los siguientes comandos desde la raíz del repositorio (`SISTEMA-LICORARA/`):

### 1. Crear la base de datos en UTF-8

```bash
psql -U postgres -c "CREATE DATABASE sistema_licorera WITH ENCODING 'UTF8' TEMPLATE template0;"
```

### 2. Ejecutar el esquema relacional (`schema.sql`)

El parámetro `-v ON_ERROR_STOP=1` garantiza que la ejecución se detenga inmediatamente ante cualquier error:

```bash
psql -U postgres -d sistema_licorera -v ON_ERROR_STOP=1 -f database/schema.sql
```

### 3. Cargar los datos semilla iniciales (`seed.sql`)

```bash
psql -U postgres -d sistema_licorera -v ON_ERROR_STOP=1 -f database/seed.sql
```

> **Idempotencia:** `seed.sql` emplea `INSERT ... ON CONFLICT (...) DO NOTHING` sobre llaves naturales únicas (`nombre`, `codigo_sku`, `numero_documento`). Puede ejecutarse múltiples veces sin generar duplicados ni errores.

---

## Verificación de la instalación

### 1. Comprobar que existen las 11 tablas del DER

```bash
psql -U postgres -d sistema_licorera -c "\dt+"
```

También puede verificar el conteo exacto mediante SQL estándar:

```sql
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_type = 'BASE TABLE'
ORDER BY table_name;
```

**Resultado esperado (11 tablas):**
1. `categoria`
2. `cliente`
3. `detalle_venta`
4. `factura`
5. `marca`
6. `metodo_pago`
7. `movimiento_inventario`
8. `producto`
9. `rol`
10. `usuario`
11. `venta`

### 2. Verificar la carga de roles y métodos de pago iniciales

```sql
SELECT id_rol, nombre, activo FROM rol ORDER BY id_rol;
SELECT id_metodo_pago, nombre, requiere_referencia FROM metodo_pago ORDER BY id_metodo_pago;
```

### 3. Verificar catálogo inicial relacionado (`PRODUCTO` – `CATEGORIA` – `MARCA`)

```sql
SELECT
    p.codigo_sku,
    p.nombre AS producto,
    c.nombre AS categoria,
    m.nombre AS marca,
    p.precio_venta,
    p.stock_actual,
    p.stock_minimo
FROM producto p
INNER JOIN categoria c ON c.id_categoria = p.id_categoria
INNER JOIN marca m ON m.id_marca = p.id_marca
ORDER BY p.id_producto;
```

### 4. Comprobar las restricciones de integridad (`RN-03` y `RNF-07`)

Si se intenta registrar un stock negativo en `producto`, PostgreSQL rechazará la operación mediante `chk_producto_stock_actual_no_negativo`:

```sql
-- Esta sentencia DEBE fallar por restricción CHECK (stock_actual >= 0):
UPDATE producto
SET stock_actual = -1
WHERE codigo_sku = 'WHI-BUC-750';
```

Para consultar el detalle completo de columnas, cardinalidades y trazabilidad de reglas de negocio, revise [`docs/modelo-datos.md`](../docs/modelo-datos.md).

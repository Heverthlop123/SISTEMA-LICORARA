# Módulo de Aplicación / Backend – Sistema de Gestión para una Licorera

Este directorio está reservado para la implementación de la capa de lógica de negocio, servicios y acceso a datos del **Sistema de Gestión para una Licorera (*La Cava Real*)**.

## Propósito dentro de la arquitectura

En el marco de la **Issue #1**, se establece esta carpeta base para desacoplar claramente:

1. **`sitio-web-empresa/`**: Sitio web informativo estático de presentación comercial (mantenido intacto).
2. **`database/`**: Definición física del esquema relacional en **PostgreSQL 15+** (`schema.sql`) y carga inicial idempotente (`seed.sql`).
3. **`backend/`**: Futura aplicación servidora encargada de exponer las operaciones transaccionales del sistema sobre las 11 entidades del DER.
4. **`docs/`**: Diccionario de datos, modelo relacional y trazabilidad de reglas de negocio (`RN`) y requisitos no funcionales (`RNF`).

## Responsabilidades previstas del Backend

- **Autenticación y control de acceso basado en roles (`ROL`, `USUARIO`):**
  - Almacenamiento exclusivo de hashes criptográficos de contraseñas mediante algoritmos adaptativos (`Argon2id` o `Bcrypt`), en estricto cumplimiento de **`RNF-01`** (nunca contraseñas en texto plano).
  - Autorización por perfil: *Administrador*, *Vendedor/Cajero*, *Encargado de inventario* y *Dueño de local*.
- **Gestión de catálogo e inventario (`CATEGORIA`, `MARCA`, `PRODUCTO`, `MOVIMIENTO_INVENTARIO`):**
  - Validación de existencias disponibles antes de confirmar salidas y registro atómico en el kardex de inventario (`RN-03`, `RNF-07`).
  - Alertas de reabastecimiento cuando `stock_actual <= stock_minimo`.
- **Operación comercial y facturación (`CLIENTE`, `METODO_PAGO`, `VENTA`, `DETALLE_VENTA`, `FACTURA`):**
  - Procesamiento transaccional (`BEGIN ... COMMIT / ROLLBACK`) de ventas, descuento de inventario y emisión del comprobante asociado.

## Estructura interna proyectada

```text
backend/
├── src/
│   ├── config/          # Conexión a PostgreSQL mediante variables de entorno (.env)
│   ├── middlewares/     # Autenticación, validación de esquemas y control de roles
│   ├── modules/         # Módulos de dominio (usuarios, catalogo, inventario, ventas, facturacion)
│   └── utils/           # Utilidades transversales (hashing, manejo de errores, auditoría)
├── tests/               # Pruebas unitarias y de integración
└── README.md            # Este documento
```

## Configuración de variables de entorno (futuras entregas)

Las credenciales de conexión a PostgreSQL se gestionarán exclusivamente mediante variables de entorno locales excluidas en [`.gitignore`](../.gitignore) (por ejemplo, `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD`), sin incluir secretos en el código fuente ni en la documentación (`RNF-01`).

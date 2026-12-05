# SISTEMA-LICORARA – Sistema de Gestión para una Licorera (*La Cava Real*)

Repositorio oficial del proyecto académico **Sistema de Gestión para una Licorera (*La Cava Real*)**, orientado a la administración integral de catálogo, control de inventario con trazabilidad (kardex), clientes, ventas en mostrador/domicilio y facturación sobre **PostgreSQL 15+**, conservando el sitio web informativo empresarial del establecimiento.

---

## Información académica y equipo del proyecto

- **Institución:** Institución Universitaria del Putumayo (Mocoa, Putumayo)
- **Asignatura:** Proyecto de Software 1
- **Docente:** Luis Carlos Jurado
- **Integrantes del equipo:**
  - **Andrés Zambrano** (`@jorgeandreszam11-commits`)
  - **David Burbano**
  - **Heverth Lopez** (`@Heverthlop123`)

---

## Alcance del proyecto

El repositorio integra dos componentes complementarios y desacoplados:

1. **Sitio web informativo empresarial (`sitio-web-empresa/`):** portal estático de presentación comercial de *La Cava Real – Licorera & Vinoteca* (HTML5, CSS3, Bootstrap 5 y JavaScript), mantenido intacto.
2. **Sistema transaccional de gestión (`database/`, `backend/`, `docs/`):** plataforma de gestión interna respaldada por un modelo relacional normalizado de **11 entidades en PostgreSQL 15+**:
   - **Seguridad y acceso:** `ROL`, `USUARIO` (cumplimiento de `RNF-01` sin contraseñas en texto plano).
   - **Catálogo y existencias:** `CATEGORIA`, `MARCA`, `PRODUCTO` (control de stock bajo `RN-03` y `RNF-07`).
   - **Clientes y recaudos:** `CLIENTE`, `METODO_PAGO`.
   - **Operación comercial y comprobantes:** `VENTA`, `DETALLE_VENTA`, `FACTURA`.
   - **Auditoría de existencias:** `MOVIMIENTO_INVENTARIO` (trazabilidad de entradas, salidas y ajustes).

---

## Estructura del repositorio

```text
SISTEMA-LICORARA/
├── sitio-web-empresa/        # Sitio web informativo estático actual (intacto)
├── backend/
│   └── README.md             # Carpeta base reservada para la aplicación/backend
├── database/
│   ├── README.md             # Guía paso a paso de creación, carga y verificación en PostgreSQL
│   ├── schema.sql            # DDL completo de las 11 entidades del DER + restricciones + índices
│   └── seed.sql              # Datos iniciales idempotentes (roles, métodos de pago, catálogos)
├── docs/
│   └── modelo-datos.md       # Diccionario de las 11 entidades, relaciones y trazabilidad RN/RNF
├── .gitignore                # Exclusiones de entorno, SO, IDEs, respaldos SQL y futuros stacks
└── README.md                 # Documentación principal del proyecto
```

---

## Inicio rápido – Base de datos (PostgreSQL 15+)

Con **PostgreSQL 15+** activo y `psql` disponible en terminal, ejecute desde la raíz del repositorio:

```bash
# 1. Crear la base de datos limpia en UTF-8
psql -U postgres -c "CREATE DATABASE sistema_licorera WITH ENCODING 'UTF8' TEMPLATE template0;"

# 2. Crear las 11 tablas, restricciones e índices del DER
psql -U postgres -d sistema_licorera -v ON_ERROR_STOP=1 -f database/schema.sql

# 3. Cargar datos semilla iniciales (idempotente)
psql -U postgres -d sistema_licorera -v ON_ERROR_STOP=1 -f database/seed.sql
```

Consulte la guía detallada de validación y consultas de prueba en [`database/README.md`](./database/README.md) y la especificación completa de entidades en [`docs/modelo-datos.md`](./docs/modelo-datos.md).

---

## Documentación de módulos

- **Guía de Base de Datos PostgreSQL:** [`database/README.md`](./database/README.md)
- **Diccionario de Datos y DER (11 entidades):** [`docs/modelo-datos.md`](./docs/modelo-datos.md)
- **Arquitectura prevista del Backend:** [`backend/README.md`](./backend/README.md)
- **Sitio Web Empresarial (*La Cava Real*):** [`sitio-web-empresa/README.md`](./sitio-web-empresa/README.md)

---

## Aviso legal del dominio

De conformidad con la legislación colombiana (Ley 124 de 1994), se prohíbe el expendio de bebidas embriagantes a menores de 18 años. El exceso de alcohol es perjudicial para la salud.

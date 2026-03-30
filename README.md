# Reporte de Uso de Diskgroups en ASM

## Para qué sirve

Un script de shell que genera un reporte de uso de los diskgroups de Oracle ASM. Lo armé para tener visibilidad rápida del espacio en disco, sobre todo en los diskgroups de FRA/RECO donde se acumulan los archivelogs y backups.

Consulta `V$ASM_DISKGROUP` y muestra tamaño total, usado, libre y porcentaje de ocupación por cada diskgroup.

## Qué hace

- Recolecta información de uso desde `V$ASM_DISKGROUP`
- Muestra por cada diskgroup: nombre, total (GB), usado (GB), libre (GB) y porcentaje
- Puede filtrar solo diskgroups de FRA/recuperación por patrón de nombre
- Salida en texto plano separada por pipes, fácil de parsear
- Solo lectura, seguro para correr en producción
- Listo para meter en cron

## Consulta base

```sql
SELECT name,
       total_mb,
       free_mb,
       (total_mb - free_mb) AS used_mb,
       ROUND((total_mb - free_mb) / total_mb * 100, 2) AS pct_used
  FROM v$asm_diskgroup
 ORDER BY name;
```

## Requisitos

- Linux con Bash
- SQL*Plus instalado
- Entorno de Oracle Grid/ASM configurado (ORACLE_HOME del Grid, ORACLE_SID de la instancia ASM)
- Usuario con acceso a `V$ASM_DISKGROUP` (normalmente `sysasm` o autenticación del SO como usuario grid)

## Cómo usarlo

Clonar el repositorio:

    git clone https://github.com/vida-rafael/reporte-uso-diskgroups-asm.git
    cd reporte-uso-diskgroups-asm

Editar la configuración del script segun el ambiente:

    vi reporte_diskgroups.sh

Dar permisos de ejecución:

    chmod +x reporte_diskgroups.sh

Ejecutar:

    ./reporte_diskgroups.sh
    # con connect string:
    ./reporte_diskgroups.sh "+asm_user/password@+ASM as sysasm"
    # filtrando solo FRA:
    ./reporte_diskgroups.sh "" "+RECO%"

## Ejemplo de salida

    DISKGROUP|TOTAL_GB|USADO_GB|LIBRE_GB|PCT_USADO
    DATA   | 914.00 | 580.15| 333.85| 63.49
    RECO   | 228.00 |  25.88| 202.12| 11.35

Se puede mandar por mail, meter en un dashboard o guardar para análisis de tendencia.

## Archivos

    reporte-uso-diskgroups-asm/
    ├── reporte_diskgroups.sh
    └── README.md

## Notas

En ambientes con Exadata es común que el diskgroup de FRA crezca sin control si no se monitorea. Este script es una forma rápida de tener el número a mano sin abrir OEM ni ASMCMD.

Se puede extender para marcar diskgroups arriba de cierto umbral (80%, 90%), generar reportes en HTML o disparar alertas por correo.

## Licencia

MIT License

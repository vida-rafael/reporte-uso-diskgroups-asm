#!/usr/bin/env bash
#
# reporte_diskgroups.sh
#
# Genera un reporte de uso de diskgroups de Oracle ASM
# (total, usado, libre, porcentaje). Pensado para monitorear
# la capacidad de FRA/RECO.
#
# Uso:
#   ./reporte_diskgroups.sh
#     -> usa "/ as sysasm" (requiere ORACLE_SID de la instancia ASM)
#
#   ./reporte_diskgroups.sh "+asm_user/password@+ASM as sysasm"
#     -> usa cadena de conexion explicita
#
#   ./reporte_diskgroups.sh "" "+RECO%"
#     -> autenticacion del SO, solo diskgroups que coincidan con '+RECO%'
#
#   ./reporte_diskgroups.sh "+asm_user/password@+ASM as sysasm" "+RECO%"
#     -> cadena de conexion + filtro de FRA
#

############################################################
# Configuracion
############################################################

CADENA_CONEXION="$1"     # opcional: ej. "+asm_user/password@+ASM as sysasm"
PATRON_FRA="$2"          # opcional: ej. "+RECO%" para filtrar diskgroups de FRA

############################################################
# Funciones auxiliares
############################################################

salir_error() {
  echo "ERROR: $1"
  exit 1
}

verificar_entorno() {
  if ! command -v sqlplus >/dev/null 2>&1; then
    salir_error "sqlplus no encontrado en PATH. Configure ORACLE_HOME y PATH para ASM."
  fi

  if [ -z "$CADENA_CONEXION" ] && [ -z "$ORACLE_SID" ]; then
    salir_error "ORACLE_SID no definido y no se proporcionó cadena de conexión (se necesita instancia ASM)."
  fi
}

ejecutar_sql() {
  if [ -n "$CADENA_CONEXION" ]; then
    sqlplus -s "$CADENA_CONEXION" <<EOF
SET PAGES 0 FEEDBACK OFF VERIFY OFF HEADING OFF ECHO OFF LINES 300 COLSEP '|' TRIMSPOOL ON
SELECT name,
       ROUND(total_mb/1024, 2) AS total_gb,
       ROUND((total_mb - free_mb)/1024, 2) AS usado_gb,
       ROUND(free_mb/1024, 2) AS libre_gb,
       ROUND((total_mb - free_mb) / total_mb * 100, 2) AS pct_usado
  FROM v\$asm_diskgroup
 WHERE ( '$PATRON_FRA' IS NULL OR name LIKE '$PATRON_FRA' )
 ORDER BY name;
EXIT
EOF
  else
    sqlplus -s "/ as sysasm" <<EOF
SET PAGES 0 FEEDBACK OFF VERIFY OFF HEADING OFF ECHO OFF LINES 300 COLSEP '|' TRIMSPOOL ON
SELECT name,
       ROUND(total_mb/1024, 2) AS total_gb,
       ROUND((total_mb - free_mb)/1024, 2) AS usado_gb,
       ROUND(free_mb/1024, 2) AS libre_gb,
       ROUND((total_mb - free_mb) / total_mb * 100, 2) AS pct_usado
  FROM v\$asm_diskgroup
 WHERE ( '$PATRON_FRA' IS NULL OR name LIKE '$PATRON_FRA' )
 ORDER BY name;
EXIT
EOF
  fi
}

############################################################
# Principal
############################################################

verificar_entorno

RESULTADO="$(ejecutar_sql)"

# Quitar lineas vacias
RESULTADO="$(echo "$RESULTADO" | sed '/^$/d')"

# Si hay error ORA-, mostrar y salir
if echo "$RESULTADO" | grep -q "ORA-"; then
  echo "$RESULTADO"
  salir_error "Error de Oracle al consultar v\$asm_diskgroup."
fi

if [ -z "$RESULTADO" ]; then
  salir_error "No se encontraron diskgroups (verifique la instancia ASM y los permisos)."
fi

echo "DISKGROUP|TOTAL_GB|USADO_GB|LIBRE_GB|PCT_USADO"
echo "$RESULTADO"

-- =============================================================================
-- Referencia 2 en la conciliacion bancaria de Frigorifico Guarani (5629621).
--
-- El query de produccion nunca recibio la columna "Referencia2" (si la tienen
-- 5629621_QA y OCHO_A). Este script agrega OJDT.Ref2 como "Referencia2".
--
-- "Referencia" sigue siendo JDT1.Ref2 a proposito: FG produccion usa la pantalla
-- estandar, cuyo matching solo lee "Referencia". Cambiarla a Ref3Line, como en
-- QA, haria perder coincidencias automaticas.
--
-- EJECUCION MANUAL. Aborta sin cambios si el query fue editado o si el script ya
-- se aplico. No afecta a otras empresas. No requiere desplegar backend/frontend.
-- =============================================================================

BEGIN;

DO $$
DECLARE
  updated_rows INTEGER;
BEGIN
  IF current_database() <> 'QONCILIA_BACK' THEN
    RAISE EXCEPTION 'Base incorrecta. Esperada QONCILIA_BACK, actual %.', current_database();
  END IF;

  UPDATE public.empresas_erp_configuraciones cfg
  SET
    query_sistema = $SISTEMA$SELECT
    T0."Ref2"                               AS "Referencia",
    T1."Ref2"                               AS "Referencia2",
    TO_VARCHAR(T0."RefDate", 'YYYY-MM-DD')  AS "Fecha",
    TO_VARCHAR(TO_BIGINT(T0."Debit"))       AS "Debito",
    TO_VARCHAR(TO_BIGINT(T0."Credit"))      AS "Credito",
    T0."TransId"                            AS "TransactionNumber",
    T0."Line_ID"                            AS "LineNumber",
    T0."Ref3Line"                           AS "Ref3Line"
FROM "FG_PROD".JDT1 T0
INNER JOIN "FG_PROD".OJDT T1
  ON T0."TransId" = T1."TransId"
WHERE
    T0."Account" = $1
    AND T0."ExtrMatch" = 0
    AND T0."RefDate" BETWEEN $2 AND $3
ORDER BY T0."RefDate" DESC$SISTEMA$,
    epc_updated_at = NOW()
  FROM public.empresas company
  WHERE cfg.emp_id = company.emp_id
    AND company.emp_id_fiscal = '5629621'
    AND cfg.epc_codigo = 'SAP_B1'
    -- Huella del query vigente al 2026-12-24.
    AND md5(cfg.query_sistema) = 'e9444216cae2437ba83b3108c1857ddd';

  GET DIAGNOSTICS updated_rows = ROW_COUNT;
  IF updated_rows <> 1 THEN
    RAISE EXCEPTION 'Se esperaba actualizar 1 configuracion y fueron %. El query ya fue modificado: revisarlo antes de continuar.', updated_rows;
  END IF;
END;
$$;

-- Verificacion (solo lectura): tiene_referencia_2 debe ser true.
SELECT
  company.emp_id_fiscal AS empresa,
  cfg.epc_codigo AS erp,
  POSITION('T1."Ref2"' IN cfg.query_sistema) > 0
    AND POSITION('"Referencia2"' IN cfg.query_sistema) > 0 AS tiene_referencia_2
FROM public.empresas_erp_configuraciones cfg
JOIN public.empresas company ON company.emp_id = cfg.emp_id
WHERE company.emp_id_fiscal = '5629621'
  AND cfg.epc_codigo = 'SAP_B1';

COMMIT;

-- Para revertir: quitar del query la linea "Referencia2" y el INNER JOIN OJDT
-- (Integraciones ERP > SAP_B1 > query sistema).

-- ============================================================
-- Analytics Setup — Agente eContrate Gabi 1.0
-- Run in: Supabase SQL Editor
-- Date: 2026-03-16
-- ============================================================

-- ============================================================
-- STEP 1: Add missing columns to Leads table
-- ============================================================

-- perfil_comportamental: behavioral profile (set after 10+ msgs or 1000+ chars)
ALTER TABLE "Leads"
ADD COLUMN IF NOT EXISTS perfil_comportamental TEXT DEFAULT NULL;

-- status: lead lifecycle stage (was referenced in workflow but never created)
-- The node `atualizar_lead_perdido` writes 'PERDIDO' to this column
ALTER TABLE "Leads"
ADD COLUMN IF NOT EXISTS status TEXT DEFAULT 'BASE';

-- Verify:
-- SELECT column_name, data_type FROM information_schema.columns
-- WHERE table_name = 'Leads' AND column_name = 'perfil_comportamental';


-- ============================================================
-- STEP 2: View — Behavioral profile distribution
-- ============================================================

CREATE OR REPLACE VIEW vw_perfil_distribuicao AS
SELECT
  perfil_comportamental,
  COUNT(*) AS total_leads,
  ROUND(COUNT(*)::numeric / NULLIF(SUM(COUNT(*)) OVER (), 0) * 100, 1) AS percentual
FROM "Leads"
WHERE perfil_comportamental IS NOT NULL
GROUP BY perfil_comportamental
ORDER BY total_leads DESC;

-- Usage: SELECT * FROM vw_perfil_distribuicao;


-- ============================================================
-- STEP 3: View — Conversion rates per behavioral profile
-- ============================================================

CREATE OR REPLACE VIEW vw_perfil_conversao AS
SELECT
  perfil_comportamental,
  COUNT(*) AS total_leads,
  COUNT(*) FILTER (WHERE status IN ('QUALIFICADO', 'AGENDADO')) AS convertidos,
  ROUND(
    COUNT(*) FILTER (WHERE status IN ('QUALIFICADO', 'AGENDADO'))::numeric
    / NULLIF(COUNT(*), 0) * 100, 1
  ) AS taxa_conversao,
  COUNT(*) FILTER (WHERE status = 'PERDIDO') AS perdidos,
  ROUND(
    COUNT(*) FILTER (WHERE status = 'PERDIDO')::numeric
    / NULLIF(COUNT(*), 0) * 100, 1
  ) AS taxa_perda,
  COUNT(*) FILTER (WHERE status = 'EM CONTATO') AS em_contato
FROM "Leads"
WHERE perfil_comportamental IS NOT NULL
GROUP BY perfil_comportamental
ORDER BY taxa_conversao DESC NULLS LAST;

-- Usage: SELECT * FROM vw_perfil_conversao;


-- ============================================================
-- Verification queries
-- ============================================================

-- 1. Check column exists
-- SELECT column_name FROM information_schema.columns
-- WHERE table_name = 'Leads' AND column_name = 'perfil_comportamental';

-- 2. Check backfill results
-- SELECT COUNT(*) AS with_profile, (SELECT COUNT(*) FROM "Leads") AS total
-- FROM "Leads" WHERE perfil_comportamental IS NOT NULL;

-- 3. Test distribution view
-- SELECT * FROM vw_perfil_distribuicao;

-- 4. Test conversion view
-- SELECT * FROM vw_perfil_conversao;

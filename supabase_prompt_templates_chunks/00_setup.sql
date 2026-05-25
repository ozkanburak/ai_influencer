-- ============================================================
-- AI INFLUENCER - GENIS PROMPT TEMPLATES KUTUPHANESI
-- ============================================================
-- Supabase Dashboard > SQL Editor icinde calistirin.
-- 22 kategori x 48 template = 1056 aktif prompt ekler/gunceller.
-- Ayni category + title varsa gunceller; tekrar calistirmak duplicate uretmez.
-- Promptlar guvenli sosyal medya gorseli icin fully clothed, tasteful,
-- non-suggestive ve filtre tetikleme ihtimali dusuk kelimelerle yazilmistir.
-- Bu seed, asagidaki kategorilerdeki eski aktif template'leri pasifler.
-- ============================================================

BEGIN;

CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE IF NOT EXISTS public.prompt_templates (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title           TEXT NOT NULL,
  category        TEXT NOT NULL,
  description     TEXT NOT NULL DEFAULT '',
  subject         TEXT NOT NULL,
  scene_json      JSONB NOT NULL DEFAULT '{}'::jsonb,
  style_hints     JSONB NOT NULL DEFAULT '[]'::jsonb,
  sort_order      INT NOT NULL DEFAULT 0,
  is_active       BOOLEAN NOT NULL DEFAULT true,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.prompt_templates ADD COLUMN IF NOT EXISTS description TEXT NOT NULL DEFAULT '';
ALTER TABLE public.prompt_templates ADD COLUMN IF NOT EXISTS subject TEXT NOT NULL DEFAULT '';
ALTER TABLE public.prompt_templates ADD COLUMN IF NOT EXISTS scene_json JSONB NOT NULL DEFAULT '{}'::jsonb;
ALTER TABLE public.prompt_templates ADD COLUMN IF NOT EXISTS style_hints JSONB NOT NULL DEFAULT '[]'::jsonb;
ALTER TABLE public.prompt_templates ADD COLUMN IF NOT EXISTS sort_order INT NOT NULL DEFAULT 0;
ALTER TABLE public.prompt_templates ADD COLUMN IF NOT EXISTS is_active BOOLEAN NOT NULL DEFAULT true;
ALTER TABLE public.prompt_templates ADD COLUMN IF NOT EXISTS created_at TIMESTAMPTZ NOT NULL DEFAULT now();

CREATE INDEX IF NOT EXISTS idx_prompt_templates_category ON public.prompt_templates(category);
CREATE INDEX IF NOT EXISTS idx_prompt_templates_active ON public.prompt_templates(is_active);
CREATE INDEX IF NOT EXISTS idx_prompt_templates_sort ON public.prompt_templates(sort_order);

-- Once ayni category + title icin olusmus eski duplicate satirlari temizle.
DELETE FROM public.prompt_templates a
USING public.prompt_templates b
WHERE a.ctid < b.ctid
  AND a.category = b.category
  AND a.title = b.title;

CREATE UNIQUE INDEX IF NOT EXISTS idx_prompt_templates_category_title
  ON public.prompt_templates(category, title);

ALTER TABLE public.prompt_templates ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "prompt_templates: herkes okuyabilir" ON public.prompt_templates;
CREATE POLICY "prompt_templates: herkes okuyabilir"
  ON public.prompt_templates FOR SELECT
  USING (true);

-- Bu seed kategorilerinde eski aktif promptlar yerine genis yeni set aktif kalsin.
UPDATE public.prompt_templates SET is_active = false WHERE category IN ('Lifestyle', 'Fashion', 'Fitness', 'Travel', 'Professional', 'Nightlife', 'Nature', 'Beauty', 'Male', 'Seasonal', 'Viral', 'Food', 'Home', 'Wellness', 'Luxury', 'Street', 'Creative', 'Tech', 'Creator', 'Editorial', 'Events', 'Learning');

-- Setup bitti. Simdi kategori dosyalarini sirayla calistirin.
COMMIT;

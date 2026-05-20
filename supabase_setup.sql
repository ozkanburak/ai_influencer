-- ============================================================
-- AI INFLUENCER - SUPABASE VERITABANI KURULUMU
-- ============================================================
-- Bu SQL'i Supabase Dashboard > SQL Editor'a yapistirip calistirin.
-- Sirasyla: 1) Tablolar, 2) Indexler, 3) RLS Politikalari, 4) Storage
-- ============================================================


-- ============================================================
-- 1. TABLOLAR
-- ============================================================

-- USERS tablosu (auth.users ile eslesen profil tablosu)
CREATE TABLE IF NOT EXISTS public.users (
  id            UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email         TEXT,
  app_user_id   TEXT,
  subscription_tier TEXT NOT NULL DEFAULT 'free',
  generations_today INT NOT NULL DEFAULT 0,
  last_generation_date TIMESTAMPTZ,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- CHARACTERS tablosu
CREATE TABLE IF NOT EXISTS public.characters (
  id              TEXT PRIMARY KEY,
  user_id         UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  name            TEXT NOT NULL,
  dna_json        JSONB NOT NULL DEFAULT '{}'::jsonb,
  reference_image_url TEXT,
  style_tags      JSONB NOT NULL DEFAULT '[]'::jsonb,
  is_main_character BOOLEAN NOT NULL DEFAULT false,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- GENERATED_IMAGES tablosu
CREATE TABLE IF NOT EXISTS public.generated_images (
  id                  TEXT PRIMARY KEY,
  character_id        TEXT NOT NULL REFERENCES public.characters(id) ON DELETE CASCADE,
  user_id             UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  scene_json          JSONB NOT NULL DEFAULT '{}'::jsonb,
  full_prompt_payload JSONB NOT NULL DEFAULT '{}'::jsonb,
  image_url           TEXT NOT NULL,
  style               TEXT NOT NULL DEFAULT 'photorealistic',
  created_at          TIMESTAMPTZ NOT NULL DEFAULT now()
);


-- ============================================================
-- 2. INDEXLER (performans icin)
-- ============================================================

ALTER TABLE public.users ADD COLUMN IF NOT EXISTS app_user_id TEXT;

CREATE UNIQUE INDEX IF NOT EXISTS idx_users_app_user_id
  ON public.users(app_user_id)
  WHERE app_user_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_characters_user_id ON public.characters(user_id);
CREATE INDEX IF NOT EXISTS idx_generated_images_user_id ON public.generated_images(user_id);
CREATE INDEX IF NOT EXISTS idx_generated_images_character_id ON public.generated_images(character_id);
CREATE INDEX IF NOT EXISTS idx_generated_images_created_at ON public.generated_images(created_at DESC);


-- ============================================================
-- 3. ROW LEVEL SECURITY (RLS)
-- ============================================================

-- Users tablosu RLS
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users: kendi profilini gorebilir"
  ON public.users FOR SELECT
  USING (auth.uid() = id);

CREATE POLICY "Users: kendi profilini ekleyebilir"
  ON public.users FOR INSERT
  WITH CHECK (auth.uid() = id);

CREATE POLICY "Users: kendi profilini guncelleyebilir"
  ON public.users FOR UPDATE
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- Characters tablosu RLS
ALTER TABLE public.characters ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Characters: kendi karakterlerini gorebilir"
  ON public.characters FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Characters: kendi karakterini ekleyebilir"
  ON public.characters FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Characters: kendi karakterini guncelleyebilir"
  ON public.characters FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Characters: kendi karakterini silebilir"
  ON public.characters FOR DELETE
  USING (auth.uid() = user_id);

-- Generated Images tablosu RLS
ALTER TABLE public.generated_images ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Images: kendi gorsellerini gorebilir"
  ON public.generated_images FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Images: kendi gorselini ekleyebilir"
  ON public.generated_images FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Images: kendi gorselini silebilir"
  ON public.generated_images FOR DELETE
  USING (auth.uid() = user_id);


-- ============================================================
-- 4. STORAGE BUCKET (images)
-- ============================================================
-- Bu kismi Supabase Dashboard > Storage > New bucket ile yapabilirsiniz.
-- Veya asagidaki SQL ile:

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'images',
  'images',
  true,
  10485760,  -- 10 MB limit
  ARRAY['image/jpeg', 'image/png', 'image/webp']
)
ON CONFLICT (id) DO UPDATE SET
  public = true,
  file_size_limit = 10485760,
  allowed_mime_types = ARRAY['image/jpeg', 'image/png', 'image/webp'];

-- Storage RLS: Herkes public gorebilir, sadece kendi dosyasini yukleyebilir
CREATE POLICY "Storage: herkes goruntuleyebilir"
  ON storage.objects FOR SELECT
  USING (bucket_id = 'images');

CREATE POLICY "Storage: auth kullanici yukleyebilir"
  ON storage.objects FOR INSERT
  WITH CHECK (bucket_id = 'images' AND auth.role() = 'authenticated');

CREATE POLICY "Storage: auth kullanici kendi dosyasini silebilir"
  ON storage.objects FOR DELETE
  USING (bucket_id = 'images' AND auth.uid()::text = (storage.foldername(name))[1]);


-- ============================================================
-- 5. OTOMATIK USER PROFILI OLUSTURMA (trigger)
-- ============================================================
-- Yeni bir auth kullanicisi olusturulunca otomatik olarak
-- public.users tablosuna profil kaydi olusturur.

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.users (id, email, app_user_id, created_at)
  VALUES (
    NEW.id,
    COALESCE(NEW.email, ''),
    NEW.raw_user_meta_data->>'app_user_id',
    NOW()
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Eger trigger zaten varsa once kaldirin
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

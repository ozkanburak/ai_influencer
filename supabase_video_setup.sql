-- =====================================================
-- VIDEO DESTEĞI — Supabase Setup
-- =====================================================

-- 1. generated_videos tablosu
CREATE TABLE IF NOT EXISTS generated_videos (
    id TEXT PRIMARY KEY,
    character_id TEXT NOT NULL REFERENCES characters(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    source_image_url TEXT NOT NULL,
    prompt TEXT NOT NULL DEFAULT '',
    duration INTEGER NOT NULL DEFAULT 4,
    resolution INTEGER NOT NULL DEFAULT 720,
    audio BOOLEAN NOT NULL DEFAULT false,
    video_url TEXT,
    credit_cost INTEGER NOT NULL DEFAULT 50,
    status TEXT NOT NULL DEFAULT 'pending',
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Index'ler
CREATE INDEX IF NOT EXISTS idx_generated_videos_character_id ON generated_videos(character_id);
CREATE INDEX IF NOT EXISTS idx_generated_videos_user_id ON generated_videos(user_id);

-- RLS
ALTER TABLE generated_videos ENABLE ROW LEVEL SECURITY;

-- Kullanıcı kendi videolarını görebilir
CREATE POLICY "users_select_own_videos" ON generated_videos
    FOR SELECT USING (auth.uid() = user_id);

-- Kullanıcı kendi videosu oluşturabilir
CREATE POLICY "users_insert_own_videos" ON generated_videos
    FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Kullanıcı kendi videosunu güncelleyebilir
CREATE POLICY "users_update_own_videos" ON generated_videos
    FOR UPDATE USING (auth.uid() = user_id);

-- Kullanıcı kendi videosunu silebilir
CREATE POLICY "users_delete_own_videos" ON generated_videos
    FOR DELETE USING (auth.uid() = user_id);

-- 2. Videos storage bucket
INSERT INTO storage.buckets (id, name, public, allowed_mime_types, file_size_limit)
VALUES (
    'videos',
    'videos',
    true,
    ARRAY['video/mp4', 'video/webm', 'video/quicktime'],
    104857600 -- 100 MB
)
ON CONFLICT (id) DO NOTHING;

-- Storage RLS — herkes okuyabilir, auth kullanıcılar yazabilir
CREATE POLICY "videos_public_read" ON storage.objects
    FOR SELECT USING (bucket_id = 'videos');

CREATE POLICY "videos_auth_upload" ON storage.objects
    FOR INSERT WITH CHECK (
        bucket_id = 'videos'
        AND auth.role() = 'authenticated'
    );

CREATE POLICY "videos_auth_update" ON storage.objects
    FOR UPDATE USING (
        bucket_id = 'videos'
        AND auth.role() = 'authenticated'
    );

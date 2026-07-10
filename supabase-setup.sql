-- ============================================================
-- CONNEXUS MEDICAL SUPPLIES — ONE-SHOT SUPABASE SETUP
-- ============================================================
-- HOW TO USE (takes ~30 seconds):
--   1. Open your new Supabase project
--   2. Left sidebar → SQL Editor → "New query"
--   3. Paste this ENTIRE file
--   4. Click "Run"
--
-- That's it. This creates every table, the storage bucket, and
-- all security policies. It is SAFE TO RE-RUN as many times as
-- you like — nothing errors on the second run.
--
-- After this, set these 3 env vars in Vercel (Settings → Env Vars)
-- and redeploy:
--   NEXT_PUBLIC_SUPABASE_URL       (Supabase → Settings → API → Project URL)
--   NEXT_PUBLIC_SUPABASE_ANON_KEY  (Supabase → Settings → API → anon public key)
--   NEXT_PUBLIC_ADMIN_PASSWORD     (any password you choose for /admin)
-- Then open /admin on your site and upload your logo + images.
-- ============================================================


-- ────────────────────────────────────────────────────────────
-- 1. TABLES
-- ────────────────────────────────────────────────────────────

-- Contact form submissions
CREATE TABLE IF NOT EXISTS contact_submissions (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  email TEXT NOT NULL,
  phone TEXT,
  subject TEXT NOT NULL,
  message TEXT NOT NULL,
  status TEXT DEFAULT 'new' CHECK (status IN ('new', 'read', 'replied', 'archived')),
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now()
);

-- Quote / product inquiry requests
CREATE TABLE IF NOT EXISTS quote_requests (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  email TEXT NOT NULL,
  phone TEXT,
  product_interest TEXT,
  message TEXT,
  status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'contacted', 'quoted', 'closed')),
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now()
);

-- Key-value store for editable site configuration
CREATE TABLE IF NOT EXISTS site_settings (
  key TEXT PRIMARY KEY,
  value JSONB NOT NULL,
  updated_at TIMESTAMPTZ DEFAULT now()
);

-- Newsletter subscribers
CREATE TABLE IF NOT EXISTS newsletter_subscribers (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  email TEXT UNIQUE NOT NULL,
  subscribed_at TIMESTAMPTZ DEFAULT now(),
  unsubscribed_at TIMESTAMPTZ
);


-- ────────────────────────────────────────────────────────────
-- 2. ENABLE ROW LEVEL SECURITY
-- ────────────────────────────────────────────────────────────
ALTER TABLE contact_submissions   ENABLE ROW LEVEL SECURITY;
ALTER TABLE quote_requests        ENABLE ROW LEVEL SECURITY;
ALTER TABLE site_settings         ENABLE ROW LEVEL SECURITY;
ALTER TABLE newsletter_subscribers ENABLE ROW LEVEL SECURITY;


-- ────────────────────────────────────────────────────────────
-- 3. TABLE POLICIES  (drop-then-create = safe to re-run)
-- ────────────────────────────────────────────────────────────

-- contact_submissions ----------------------------------------
DROP POLICY IF EXISTS "Anyone can submit a contact form"        ON contact_submissions;
DROP POLICY IF EXISTS "Authenticated users can view submissions" ON contact_submissions;
DROP POLICY IF EXISTS "Authenticated users can update submissions" ON contact_submissions;
DROP POLICY IF EXISTS "Authenticated users can delete submissions" ON contact_submissions;

CREATE POLICY "Anyone can submit a contact form"
  ON contact_submissions FOR INSERT TO anon WITH CHECK (true);
CREATE POLICY "Authenticated users can view submissions"
  ON contact_submissions FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can update submissions"
  ON contact_submissions FOR UPDATE TO authenticated USING (true) WITH CHECK (true);
CREATE POLICY "Authenticated users can delete submissions"
  ON contact_submissions FOR DELETE TO authenticated USING (true);

-- quote_requests ---------------------------------------------
DROP POLICY IF EXISTS "Anyone can submit a quote request"     ON quote_requests;
DROP POLICY IF EXISTS "Authenticated users can view quotes"   ON quote_requests;
DROP POLICY IF EXISTS "Authenticated users can update quotes" ON quote_requests;
DROP POLICY IF EXISTS "Authenticated users can delete quotes" ON quote_requests;

CREATE POLICY "Anyone can submit a quote request"
  ON quote_requests FOR INSERT TO anon WITH CHECK (true);
CREATE POLICY "Authenticated users can view quotes"
  ON quote_requests FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can update quotes"
  ON quote_requests FOR UPDATE TO authenticated USING (true) WITH CHECK (true);
CREATE POLICY "Authenticated users can delete quotes"
  ON quote_requests FOR DELETE TO authenticated USING (true);

-- site_settings ----------------------------------------------
DROP POLICY IF EXISTS "Anyone can read site settings"          ON site_settings;
DROP POLICY IF EXISTS "Authenticated users can upsert settings" ON site_settings;
DROP POLICY IF EXISTS "Authenticated users can update settings" ON site_settings;

CREATE POLICY "Anyone can read site settings"
  ON site_settings FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY "Authenticated users can upsert settings"
  ON site_settings FOR INSERT TO authenticated WITH CHECK (true);
CREATE POLICY "Authenticated users can update settings"
  ON site_settings FOR UPDATE TO authenticated USING (true) WITH CHECK (true);

-- newsletter_subscribers -------------------------------------
DROP POLICY IF EXISTS "Anyone can subscribe to newsletter"      ON newsletter_subscribers;
DROP POLICY IF EXISTS "Authenticated users can view subscribers" ON newsletter_subscribers;
DROP POLICY IF EXISTS "Authenticated users can manage subscribers" ON newsletter_subscribers;

CREATE POLICY "Anyone can subscribe to newsletter"
  ON newsletter_subscribers FOR INSERT TO anon WITH CHECK (true);
CREATE POLICY "Authenticated users can view subscribers"
  ON newsletter_subscribers FOR SELECT TO authenticated USING (true);
CREATE POLICY "Authenticated users can manage subscribers"
  ON newsletter_subscribers FOR UPDATE TO authenticated USING (true) WITH CHECK (true);


-- ────────────────────────────────────────────────────────────
-- 4. DEFAULT SITE SETTINGS
-- ────────────────────────────────────────────────────────────
INSERT INTO site_settings (key, value) VALUES
  ('company_name',    '"Connexus Medical Supplies"'),
  ('company_phone',   '"+1 (512) 872-1111"'),
  ('company_email',   '"info@connexusmedsupplies.com"'),
  ('company_address', '{"street": "30 N Gould St Suite R", "city": "Sheridan", "state": "WY", "zip": "82801"}'),
  ('business_hours',  '{"weekday": "Monday - Friday: 9:00 AM - 6:00 PM", "saturday": "Saturday: 10:00 AM - 4:00 PM", "emergency": "Emergency: 24/7 Available"}')
ON CONFLICT (key) DO NOTHING;


-- ────────────────────────────────────────────────────────────
-- 5. AUTO-UPDATE updated_at TRIGGERS  (drop-then-create)
-- ────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS contact_submissions_updated_at ON contact_submissions;
CREATE TRIGGER contact_submissions_updated_at
  BEFORE UPDATE ON contact_submissions
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

DROP TRIGGER IF EXISTS quote_requests_updated_at ON quote_requests;
CREATE TRIGGER quote_requests_updated_at
  BEFORE UPDATE ON quote_requests
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

DROP TRIGGER IF EXISTS site_settings_updated_at ON site_settings;
CREATE TRIGGER site_settings_updated_at
  BEFORE UPDATE ON site_settings
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();


-- ────────────────────────────────────────────────────────────
-- 6. STORAGE BUCKET FOR SITE IMAGES  (logo, hero, products…)
-- ────────────────────────────────────────────────────────────
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'site-images',
  'site-images',
  true,
  5242880,  -- 5 MB max per file
  ARRAY['image/png', 'image/jpeg', 'image/webp', 'image/svg+xml', 'image/x-icon', 'image/gif']
)
ON CONFLICT (id) DO UPDATE SET
  public = true,
  file_size_limit = 5242880,
  allowed_mime_types = ARRAY['image/png', 'image/jpeg', 'image/webp', 'image/svg+xml', 'image/x-icon', 'image/gif'];


-- ────────────────────────────────────────────────────────────
-- 7. STORAGE POLICIES  (drop-then-create = safe to re-run)
-- ────────────────────────────────────────────────────────────
-- Note: the admin image manager uploads with the public anon key,
-- so anon is allowed to write to THIS bucket only. Public read is
-- required so images load on the live website.
DROP POLICY IF EXISTS "Public read access for site images" ON storage.objects;
DROP POLICY IF EXISTS "Allow image uploads to site-images"  ON storage.objects;
DROP POLICY IF EXISTS "Allow image updates in site-images"  ON storage.objects;
DROP POLICY IF EXISTS "Allow image deletes in site-images"  ON storage.objects;

CREATE POLICY "Public read access for site images"
  ON storage.objects FOR SELECT TO anon, authenticated
  USING (bucket_id = 'site-images');

CREATE POLICY "Allow image uploads to site-images"
  ON storage.objects FOR INSERT TO anon, authenticated
  WITH CHECK (bucket_id = 'site-images');

CREATE POLICY "Allow image updates in site-images"
  ON storage.objects FOR UPDATE TO anon, authenticated
  USING (bucket_id = 'site-images')
  WITH CHECK (bucket_id = 'site-images');

CREATE POLICY "Allow image deletes in site-images"
  ON storage.objects FOR DELETE TO anon, authenticated
  USING (bucket_id = 'site-images');


-- ────────────────────────────────────────────────────────────
-- 8. INDEXES
-- ────────────────────────────────────────────────────────────
CREATE INDEX IF NOT EXISTS idx_contact_submissions_status  ON contact_submissions(status);
CREATE INDEX IF NOT EXISTS idx_contact_submissions_created ON contact_submissions(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_quote_requests_status       ON quote_requests(status);
CREATE INDEX IF NOT EXISTS idx_quote_requests_created      ON quote_requests(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_newsletter_email            ON newsletter_subscribers(email);


-- ════════════════════════════════════════════════════════════
-- DONE. Verify with this quick check (optional):
--   SELECT 'tables' AS kind, count(*) FROM information_schema.tables
--     WHERE table_name IN
--       ('contact_submissions','quote_requests','site_settings','newsletter_subscribers')
--   UNION ALL
--   SELECT 'bucket', count(*) FROM storage.buckets WHERE id = 'site-images';
-- Expected: tables = 4, bucket = 1.
--
-- Next: set the 3 env vars in Vercel (top of this file), redeploy,
-- then go to /admin and upload your logo + product images.
-- ════════════════════════════════════════════════════════════

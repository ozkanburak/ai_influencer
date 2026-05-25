# Supabase Prompt Templates Chunk Load

SQL Editor ana dosyayi buyuk bulursa bu klasordeki dosyalari kullan.

Calistirma sirasi:

1. `00_setup.sql`
2. `01_lifestyle.sql` dosyasindan `22_learning.sql` dosyasina kadar tum kategori dosyalari
3. `99_verify_counts.sql`

Beklenen sonuc:

- Aktif prompt toplamı: `1056`
- Her kategori: `48` aktif prompt

Dosyalar idempotenttir: tekrar calistirdiginda `category + title` uzerinden update eder, duplicate uretmez.

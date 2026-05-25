-- Seed sonrasi kontrol sorgulari
SELECT COUNT(*) AS active_prompt_count
FROM public.prompt_templates
WHERE is_active = true;

SELECT category, COUNT(*) AS active_count
FROM public.prompt_templates
WHERE is_active = true
GROUP BY category
ORDER BY category;

-- Helpster Care v2.0.0 Supabase Setup — Part 9 of 9
INSERT INTO templates (tenant_id, module_type, name, style_key, layout_json, css_tokens, is_default)
SELECT '11111111-1111-4111-8111-111111111111', v.module_type, v.name, v.style_key, v.layout_json::JSONB, v.css_tokens::JSONB, v.is_default
FROM (VALUES
    ('INVOICE',      'Classic Hospital Invoice',  'classic',        '{"showQr":true,"showLogo":true,"columns":["item","qty","rate","total"]}', '{"primary":"#0E7C7B","accent":"#F59E0B"}', true),
    ('INVOICE',      'Modern Emerald Invoice',    'modern',         '{"showQr":true,"showLogo":true,"headerBand":true}',                      '{"primary":"#065F5B","accent":"#10B981"}', false),
    ('INVOICE',      'Minimalist Receipt',        'minimalist',     '{"showQr":true,"compact":true}',                                         '{"primary":"#0F172A","accent":"#0E7C7B"}', false),
    ('REPORT',       'Formal Clinical Report',    'formal',         '{"showQr":true,"showMetrics":true,"signatureLine":true}',                '{"primary":"#0E7C7B","accent":"#0284C7"}', true),
    ('REPORT',       'Scientific Audit Report',   'scientific',     '{"showQr":true,"twoColumn":true}',                                       '{"primary":"#1E293B","accent":"#0E7C7B"}', false),
    ('REPORT',       'Stylish Impact Brief',      'stylish',        '{"showQr":true,"bannerHeader":true}',                                    '{"primary":"#064E3B","accent":"#F59E0B"}', false),
    ('CERTIFICATE',  'Elegant Medical Seal',      'elegant',        '{"showQr":true,"borderStyle":"double","watermark":true}',                '{"primary":"#0E7C7B","accent":"#D97706"}', true),
    ('CERTIFICATE',  'Bold Charity Grant',        'bold',           '{"showQr":true,"borderStyle":"solid"}',                                  '{"primary":"#065F5B","accent":"#F59E0B"}', false),
    ('CERTIFICATE',  'Modern Fitness Certificate','modern',         '{"showQr":true,"cleanHeader":true}',                                     '{"primary":"#0F766E","accent":"#14B8A6"}', false),
    ('PRESCRIPTION', 'Doctor Classic Rx',         'doctor_classic', '{"showQr":true,"rxSymbol":true,"bmdcBlock":true,"genericOnly":true}',    '{"primary":"#0E7C7B","accent":"#0F172A"}', true),
    ('PRESCRIPTION', 'Modern Medical Rx',         'modern_medical', '{"showQr":true,"rxSymbol":true,"redFlagsBox":true}',                     '{"primary":"#0369A1","accent":"#0E7C7B"}', false),
    ('PRESCRIPTION', 'Pediatric Care Rx',         'pediatric',      '{"showQr":true,"weightDosageGrid":true,"guardianBlock":true}',           '{"primary":"#0D9488","accent":"#F59E0B"}', false)
) AS v(module_type, name, style_key, layout_json, css_tokens, is_default)
WHERE NOT EXISTS (
    SELECT 1 FROM templates t
    WHERE t.tenant_id = '11111111-1111-4111-8111-111111111111'
      AND t.module_type = v.module_type
      AND t.style_key = v.style_key
);

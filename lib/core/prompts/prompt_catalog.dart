import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';


/// `i18n: {"tr": {"title": "...", "category": "...", "description": "..."}}`
/// alanını okur. Gösterim dili ekranda seçilir (uygulama dili değişince anında).
Map<String, Map<String, String>> _readI18n(Object? raw) {
  if (raw is! Map) return const {};
  final result = <String, Map<String, String>>{};
  raw.forEach((lang, value) {
    if (value is Map) {
      result[lang.toString()] = value.map(
        (k, v) => MapEntry(k.toString(), v?.toString() ?? ''),
      );
    }
  });
  return result;
}

String _pick(
  Map<String, Map<String, String>> i18n,
  String lang,
  String key,
  String fallback,
) {
  final value = i18n[lang]?[key]?.trim();
  return (value == null || value.isEmpty) ? fallback : value;
}

class PromptCatalog {
  const PromptCatalog({
    required this.composer,
    required this.generation,
    required this.advancedFields,
    required this.promptLibrary,
    required this.contentAngles,
    required this.starterScenes,
  });

  final PromptComposer composer;
  final PromptGenerationDefaults generation;
  final List<PromptFieldConfig> advancedFields;
  final List<PromptSceneTemplate> promptLibrary;
  final List<PromptContentTemplate> contentAngles;
  final List<PromptSceneTemplate> starterScenes;

  factory PromptCatalog.fromJson(Map<String, dynamic> json) {
    return PromptCatalog(
      composer: PromptComposer.fromJson(
        json['composer'] as Map<String, dynamic>? ?? const {},
      ),
      generation: PromptGenerationDefaults.fromJson(
        json['generation'] as Map<String, dynamic>? ?? const {},
      ),
      advancedFields: (json['advancedFields'] as List<dynamic>? ?? const [])
          .map(
            (item) => PromptFieldConfig.fromJson(
              item as Map<String, dynamic>? ?? const {},
            ),
          )
          .toList(),
      promptLibrary: (json['promptLibrary'] as List<dynamic>? ?? const [])
          .map(
            (item) => PromptSceneTemplate.fromJson(
              item as Map<String, dynamic>? ?? const {},
            ),
          )
          .toList(),
      contentAngles: (json['contentAngles'] as List<dynamic>? ?? const [])
          .map(
            (item) => PromptContentTemplate.fromJson(
              item as Map<String, dynamic>? ?? const {},
            ),
          )
          .toList(),
      starterScenes: (json['starterScenes'] as List<dynamic>? ?? const [])
          .map(
            (item) => PromptSceneTemplate.fromJson(
              item as Map<String, dynamic>? ?? const {},
            ),
          )
          .toList(),
    );
  }

  PromptFieldConfig fieldById(String id) {
    return advancedFields.firstWhere(
      (field) => field.id == id,
      orElse: () => PromptFieldConfig(
        id: id,
        label: id,
        placeholder: '',
        defaultValue: '',
      ),
    );
  }

  PromptSceneTemplate? promptTemplateById(String? id) {
    if (id == null || id.isEmpty) return null;
    return promptLibrary.where((item) => item.id == id).firstOrNull;
  }

  PromptContentTemplate? contentTemplateById(String? id) {
    if (id == null || id.isEmpty) return null;
    return contentAngles.where((item) => item.id == id).firstOrNull;
  }

  /// promptLibrary'yi değiştirip yeni bir PromptCatalog döner.
  /// Diğer alanlar (composer, generation, advancedFields, contentAngles, starterScenes) korunur.
  PromptCatalog _withPromptLibrary(List<PromptSceneTemplate> newLibrary) {
    return PromptCatalog(
      composer: composer,
      generation: generation,
      advancedFields: advancedFields,
      promptLibrary: newLibrary,
      contentAngles: contentAngles,
      starterScenes: starterScenes,
    );
  }

  static PromptCatalog fallback() {
    return PromptCatalog(
      composer: const PromptComposer(
        title: 'Social Post Prompt',
        subtitle: 'Use the approved reference image to keep the same identity.',
        promptPlaceholder:
            'Example: mirror selfie after pilates, warm lamp light, handheld iPhone frame',
      ),
      generation: const PromptGenerationDefaults(
        defaultStyle:
            'candid iPhone social media photo, authentic lifestyle snapshot, natural skin texture, lightly imperfect',
        negativePrompt:
            'cgi look, plastic skin, wax face, doll face, cartoon, illustration, 3d render, beauty retouch, airbrushed skin, poreless skin, studio flash, unreal symmetry, overly perfect face, ai artifacts, watermark, text, different person, identity drift',
        metaDefaults: {
          'quality': 'realistic phone photo',
          'resolution': '2k',
          'camera': 'iPhone 15 Pro',
          'lens': '24mm wide',
          'aspect_ratio': '9:16',
          'style':
              'real iPhone capture, practical light only, subtle sensor grain, natural skin texture',
        },
        realismBoosters: [
          'natural pores, tiny asymmetries, and believable anatomy',
          'practical lighting only, no beauty filter',
          'handheld framing with slight lens distortion',
          'same identity across every generation',
        ],
      ),
      advancedFields: const [
        PromptFieldConfig(
          id: 'location',
          label: 'Location',
          placeholder: 'Example: apartment mirror corner',
          defaultValue: 'indoor apartment mirror corner with a warm lamp',
        ),
        PromptFieldConfig(
          id: 'time',
          label: 'Time',
          placeholder: 'Example: late evening',
          defaultValue: 'late evening',
        ),
        PromptFieldConfig(
          id: 'atmosphere',
          label: 'Atmosphere',
          placeholder: 'Example: candid and natural',
          defaultValue: 'candid, quiet, unfiltered social media mood',
        ),
        PromptFieldConfig(
          id: 'pose',
          label: 'Pose',
          placeholder: 'Example: natural mirror selfie',
          defaultValue: 'natural mirror selfie, relaxed posture',
        ),
        PromptFieldConfig(
          id: 'expression',
          label: 'Expression',
          placeholder: 'Example: subtle confident smirk',
          defaultValue: 'subtle confident smirk, calm eye contact',
        ),
        PromptFieldConfig(
          id: 'outfit',
          label: 'Outfit',
          placeholder: 'Example: fitted casual top',
          defaultValue: 'simple fitted top and casual shorts',
        ),
      ],
      promptLibrary: const [],
      contentAngles: const [],
      starterScenes: const [],
    );
  }
}

class PromptComposer {
  const PromptComposer({
    required this.title,
    required this.subtitle,
    required this.promptPlaceholder,
  });

  final String title;
  final String subtitle;
  final String promptPlaceholder;

  factory PromptComposer.fromJson(Map<String, dynamic> json) {
    return PromptComposer(
      title: json['title']?.toString() ?? 'Social Post Prompt',
      subtitle:
          json['subtitle']?.toString() ??
          'Use the approved reference image to keep the same identity.',
      promptPlaceholder:
          json['promptPlaceholder']?.toString() ??
          'Describe the post like a real phone capture.',
    );
  }
}

class PromptGenerationDefaults {
  const PromptGenerationDefaults({
    required this.defaultStyle,
    required this.negativePrompt,
    required this.metaDefaults,
    required this.realismBoosters,
  });

  final String defaultStyle;
  final String negativePrompt;
  final Map<String, String> metaDefaults;
  final List<String> realismBoosters;

  factory PromptGenerationDefaults.fromJson(Map<String, dynamic> json) {
    return PromptGenerationDefaults(
      defaultStyle:
          json['defaultStyle']?.toString() ??
          'candid iPhone social media photo, authentic, minimally retouched',
      negativePrompt: json['negativePrompt']?.toString() ?? '',
      metaDefaults: Map<String, String>.from(
        json['metaDefaults'] as Map? ?? const {},
      ),
      realismBoosters: (json['realismBoosters'] as List<dynamic>? ?? const [])
          .map((item) => item.toString())
          .toList(),
    );
  }
}

class PromptFieldConfig {
  const PromptFieldConfig({
    required this.id,
    required this.label,
    required this.placeholder,
    required this.defaultValue,
  });

  final String id;
  final String label;
  final String placeholder;
  final String defaultValue;

  factory PromptFieldConfig.fromJson(Map<String, dynamic> json) {
    return PromptFieldConfig(
      id: json['id']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      placeholder: json['placeholder']?.toString() ?? '',
      defaultValue: json['defaultValue']?.toString() ?? '',
    );
  }
}

class PromptSceneTemplate {
  const PromptSceneTemplate({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.subject,
    required this.scene,
    required this.styleHints,
    this.i18n = const {},
  });

  final String id;
  final String title;
  final String category;
  final String description;
  final String subject;
  final Map<String, String> scene;
  final List<String> styleHints;

  /// Dil koduna göre başlık/kategori/açıklama çevirileri.
  final Map<String, Map<String, String>> i18n;

  String titleFor(String lang) => _pick(i18n, lang, 'title', title);
  String categoryFor(String lang) => _pick(i18n, lang, 'category', category);
  String descriptionFor(String lang) =>
      _pick(i18n, lang, 'description', description);

  factory PromptSceneTemplate.fromJson(Map<String, dynamic> json) {
    return PromptSceneTemplate(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      subject: json['subject']?.toString() ?? '',
      scene: Map<String, String>.from(json['scene'] as Map? ?? const {}),
      styleHints: (json['styleHints'] as List<dynamic>? ?? const [])
          .map((item) => item.toString())
          .toList(),
      i18n: _readI18n(json['i18n']),
    );
  }
}

class PromptContentTemplate {
  const PromptContentTemplate({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.textPrompt,
    required this.subject,
    required this.scene,
    required this.styleHints,
    this.i18n = const {},
  });

  final String id;
  final String title;
  final String category;
  final String description;
  final String textPrompt;
  final String subject;
  final Map<String, String> scene;
  final List<String> styleHints;

  /// Dil koduna göre başlık/kategori/açıklama çevirileri.
  final Map<String, Map<String, String>> i18n;

  String titleFor(String lang) => _pick(i18n, lang, 'title', title);
  String categoryFor(String lang) => _pick(i18n, lang, 'category', category);
  String descriptionFor(String lang) =>
      _pick(i18n, lang, 'description', description);

  factory PromptContentTemplate.fromJson(Map<String, dynamic> json) {
    return PromptContentTemplate(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      textPrompt: json['textPrompt']?.toString() ?? '',
      subject: json['subject']?.toString() ?? '',
      scene: Map<String, String>.from(json['scene'] as Map? ?? const {}),
      styleHints: (json['styleHints'] as List<dynamic>? ?? const [])
          .map((item) => item.toString())
          .toList(),
      i18n: _readI18n(json['i18n']),
    );
  }
}

class PromptCatalogLoader {
  static const _cacheKey = 'prompt_templates_cache_v3';

  /// Yükleme sırası:
  /// 1. Lokal JSON'dan base catalog'u yükle (composer, generation, advancedFields, contentAngles, starterScenes)
  /// 2. Supabase'den prompt_templates tablosunu çek → promptLibrary olarak kullan
  /// 3. Supabase başarısız olursa → SharedPreferences cache'inden dene
  /// 4. Cache de yoksa → lokal JSON'daki promptLibrary'yi kullan (fallback)
  static Future<PromptCatalog> load() async {
    PromptCatalog baseCatalog;
    try {
      final raw = await rootBundle.loadString(
        'assets/config/prompt_catalog.json',
      );
      baseCatalog = PromptCatalog.fromJson(
        jsonDecode(raw) as Map<String, dynamic>? ?? const {},
      );
    } catch (_) {
      baseCatalog = PromptCatalog.fallback();
    }

    // Supabase'den prompt template'leri çekmeyi dene
    final remoteTemplates = await _fetchRemoteTemplates();
    if (remoteTemplates.isNotEmpty) {
      return baseCatalog._withPromptLibrary(remoteTemplates);
    }

    // Supabase başarısız → cache'den dene
    final cachedTemplates = await _loadCachedTemplates();
    if (cachedTemplates.isNotEmpty) {
      return baseCatalog._withPromptLibrary(cachedTemplates);
    }

    // Hiçbiri yok → lokal JSON'daki promptLibrary ile devam et
    return baseCatalog;
  }

  /// Supabase'den prompt_templates çek ve cache'le.
  static Future<List<PromptSceneTemplate>> _fetchRemoteTemplates() async {
    try {
      final service = _lazySupabaseService;
      if (service == null) return [];

      final rawList = await service.fetchPromptTemplates();
      if (rawList.isEmpty) return [];

      final templates = rawList.map(_mapToSceneTemplate).toList();

      // Başarılı çekim → SharedPreferences'a cache'le
      _cacheTemplates(rawList);

      return templates;
    } catch (e) {
      debugPrint('PromptCatalogLoader._fetchRemoteTemplates: $e');
      return [];
    }
  }

  /// SharedPreferences'tan cache'lenmiş template'leri yükle.
  static Future<List<PromptSceneTemplate>> _loadCachedTemplates() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString(_cacheKey);
      if (cached == null || cached.isEmpty) return [];

      final rawList = (jsonDecode(cached) as List<dynamic>)
          .map((item) => item as Map<String, dynamic>)
          .toList();
      return rawList.map(_mapToSceneTemplate).toList();
    } catch (e) {
      debugPrint('PromptCatalogLoader._loadCachedTemplates: $e');
      return [];
    }
  }

  /// Template'leri SharedPreferences'a cache'le.
  static Future<void> _cacheTemplates(
    List<Map<String, dynamic>> rawList,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(rawList));
    } catch (_) {}
  }

  /// Supabase row → PromptSceneTemplate dönüşümü.
  static PromptSceneTemplate _mapToSceneTemplate(Map<String, dynamic> row) {
    final sceneJson = row['scene_json'] as Map<String, dynamic>? ?? {};
    final styleHints = (row['style_hints'] as List<dynamic>? ?? [])
        .map((item) => item.toString())
        .toList();

    return PromptSceneTemplate(
      id: row['id']?.toString() ?? '',
      title: row['title']?.toString() ?? '',
      category: row['category']?.toString() ?? '',
      description: row['description']?.toString() ?? '',
      subject: row['subject']?.toString() ?? '',
      scene: Map<String, String>.from(
        sceneJson.map((k, v) => MapEntry(k, v?.toString() ?? '')),
      ),
      styleHints: styleHints,
      i18n: _readI18n(row['i18n']),
    );
  }

  /// SupabaseService'i lazy olarak al (init olmamış olabilir).
  static _SupabaseServiceProxy? get _lazySupabaseService {
    try {
      final svc = _SupabaseServiceProxy();
      if (!svc.isAvailable) return null;
      return svc;
    } catch (_) {
      return null;
    }
  }
}

/// SupabaseService'e doğrudan import bağımlılığı olmadan erişim.
/// (prompt_catalog.dart → supabase_service.dart döngüsel import'u önler)
class _SupabaseServiceProxy {
  bool get isAvailable {
    try {
      return Supabase.instance.client.auth.currentUser != null ||
          true; // prompt_templates public, auth gerekmez
    } catch (_) {
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> fetchPromptTemplates() async {
    try {
      final data = await Supabase.instance.client
          .from('prompt_templates')
          .select()
          .eq('is_active', true)
          .order('sort_order', ascending: true);
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      debugPrint('_SupabaseServiceProxy.fetchPromptTemplates: $e');
      return [];
    }
  }
}

final promptCatalogProvider = Provider<PromptCatalog>((ref) {
  throw UnimplementedError('promptCatalogProvider must be overridden');
});

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
            'candid iPhone social media photo, authentic, minimally retouched',
        negativePrompt:
            'cgi look, plastic skin, cartoon, illustration, 3d render, beauty retouch, airbrushed skin, studio flash, ai artifacts, watermark, text, different person, identity drift',
        metaDefaults: {
          'quality': 'ultra photorealistic',
          'resolution': '2k',
          'camera': 'iPhone 15 Pro',
          'lens': '24mm wide',
          'aspect_ratio': '9:16',
          'style':
              'raw iPhone capture, practical light only, subtle sensor grain, natural skin texture',
        },
        realismBoosters: [
          'natural pores and believable anatomy',
          'practical lighting only',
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
  });

  final String id;
  final String title;
  final String category;
  final String description;
  final String subject;
  final Map<String, String> scene;
  final List<String> styleHints;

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
  });

  final String id;
  final String title;
  final String category;
  final String description;
  final String textPrompt;
  final String subject;
  final Map<String, String> scene;
  final List<String> styleHints;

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
    );
  }
}

class PromptCatalogLoader {
  static Future<PromptCatalog> load() async {
    try {
      final raw = await rootBundle.loadString(
        'assets/config/prompt_catalog.json',
      );
      return PromptCatalog.fromJson(
        jsonDecode(raw) as Map<String, dynamic>? ?? const {},
      );
    } catch (_) {
      return PromptCatalog.fallback();
    }
  }
}

final promptCatalogProvider = Provider<PromptCatalog>((ref) {
  throw UnimplementedError('promptCatalogProvider must be overridden');
});

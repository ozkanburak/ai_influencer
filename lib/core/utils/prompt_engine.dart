import 'package:ai_influencer/domain/entities/character.dart';

class PromptEngine {
  /// Compiles a complete JSON payload for GPT Image 2 on Replicate
  static Map<String, dynamic> buildReplicatePayload({
    required Character character,
    required Map<String, dynamic> sceneConfig,
    required Map<String, dynamic> metaConfig,
  }) {
    return {
      "version": "openai/gpt-image-2",
      "meta": {"quality": "low", ...metaConfig},
      "character_lock": character.dnaJson,
      "subject": sceneConfig["subject"] ?? {},
      "scene": sceneConfig["scene"] ?? {},
      "negative_prompt": DefaultPrompts.negative,
    };
  }
}

class DefaultPrompts {
  static const String negative =
      "studio lighting, professional photography, dslr, camera lens, cartoon, 3d render, plastic, CGI, ai generated look, beauty filter, poreless skin, airbrushed skin, unreal symmetry, high contrast, dramatic lighting, oversaturated, deformed, blurry";

  static const Map<String, dynamic> metaIPhoneSelfie = {
    "camera_model": "iPhone 15 Pro, front camera",
    "aspect_ratio": "9:16",
    "style":
        "amateur smartphone photo, mirror selfie, natural room lighting, slightly grainy, casual pose, authentic social media look, soft everyday appearance",
    "negative_prompt": negative,
  };

  static const Map<String, dynamic> metaDSLRPortrait = {
    "camera": "Sony A7R V",
    "lens": "85mm f1.4",
    "aspect_ratio": "4:5",
    "style": "professional studio portrait, cinematic lighting, sharp focus",
  };
}

enum ImageGenerationQuality {
  low('low', 15, 'image_quality_low'),
  medium('medium', 30, 'image_quality_medium'),
  high('high', 45, 'image_quality_high');

  const ImageGenerationQuality(this.apiValue, this.creditCost, this.labelKey);

  final String apiValue;
  final int creditCost;
  final String labelKey;
}

class ImageCreditCalculator {
  const ImageCreditCalculator._();

  static int calculate(ImageGenerationQuality quality) => quality.creditCost;
}

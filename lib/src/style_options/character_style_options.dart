import '../options.dart';

/// Shared eye and mouth options for styles that support all four fields.
abstract class DiceBearCharacterStyleOptions extends DiceBearStyleOptions {
  /// Creates character options for [style].
  DiceBearCharacterStyleOptions(
    super.style, {
    DiceBearVariants? eyesVariant,
    num? eyesProbability,
    DiceBearVariants? mouthVariant,
    num? mouthProbability,
    required Map<String, Object?> values,
  }) : super(
         values: {
           ...values,
           'eyesVariant': eyesVariant,
           'eyesProbability': eyesProbability,
           'mouthVariant': mouthVariant,
           'mouthProbability': mouthProbability,
         },
       );

  /// The permitted eye variants.
  DiceBearVariants? get eyesVariant =>
      values['eyesVariant'] as DiceBearVariants?;

  /// The eye visibility probability.
  num? get eyesProbability => values['eyesProbability'] as num?;

  /// The permitted mouth variants.
  DiceBearVariants? get mouthVariant =>
      values['mouthVariant'] as DiceBearVariants?;

  /// The mouth visibility probability.
  num? get mouthProbability => values['mouthProbability'] as num?;
}

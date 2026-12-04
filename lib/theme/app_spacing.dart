import 'package:flutter/material.dart';

@immutable
class AppSpacing extends ThemeExtension<AppSpacing> {
  final double small;
  final double medium;
  final double large;
  final double extraLarge;

  const AppSpacing({
    required this.small,
    required this.medium,
    required this.large,
    required this.extraLarge,
  });

//copyWith allows the user to create a new instance of the AppSpacing class 
//with modified values for any of the properties. 
//If a property is not provided, it will default to the value of the current instance.
  @override
  AppSpacing copyWith({
    double? small,
    double? medium,
    double? large,
    double? extraLarge,
  }) {
    return AppSpacing(
      small: small ?? this.small,
      medium: medium ?? this.medium,
      large: large ?? this.large,
      extraLarge: extraLarge ?? this.extraLarge,
    );
  }

//lerp stands for linear interpolation.
//it calculate an intermediate value between the current instance and another instance
// of the AppSpacing class based on a given interpolation factor t.
  @override
  AppSpacing lerp(
    covariant AppSpacing? other,
    double t,
  ) {
    if (other == null) return this;

    return AppSpacing(
      small: small + (other.small - small) * t,
      medium: medium + (other.medium - medium) * t,
      large: large + (other.large - large) * t,
      extraLarge:
          extraLarge + (other.extraLarge - extraLarge) * t,
    );
  }
}
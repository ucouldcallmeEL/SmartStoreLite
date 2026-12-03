import 'package:flutter/material.dart';


class AppSpacing extends ThemeExtension<AppSpacing>{

  const AppSpacing({required this.gap});

  final double gap;

  //lets flutter make a modified copy of the extension
  @override
  AppSpacing copyWith({double? gap}){
    return AppSpacing(gap: gap ?? this.gap);
  }

  //lets flutter interpolate its value during theme translations
  @override
  AppSpacing lerp(AppSpacing? other, double t){
    if(other == null) return this;
    return AppSpacing(gap: gap + (other.gap - gap) * t);
  }
}

ThemeData buildAppTheme(Brightness brightness){
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Colors.teal,
      brightness: brightness,
    ),
    extensions: const [AppSpacing(gap: 16)],
  );
}
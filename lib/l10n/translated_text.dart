import 'package:flutter/material.dart';

import 'app_language.dart';

/// [Text] yang menerjemahkan teks antarmuka secara otomatis.
///
/// Widget ini dipakai supaya seluruh label existing tetap ditulis dalam Bahasa
/// Indonesia, tetapi tampil dalam bahasa yang sedang dipilih pengguna.
class TText extends Text {
  TText(
    String data, {
    super.key,
    super.style,
    super.strutStyle,
    super.textAlign,
    super.textDirection,
    super.locale,
    super.softWrap,
    super.overflow,
    super.textScaler,
    super.maxLines,
    super.semanticsLabel,
    super.semanticsIdentifier,
    super.textWidthBasis,
    super.textHeightBehavior,
    super.selectionColor,
  }) : super(t(data));
}

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;

/// Arabic text is written from right to left, other text from left to right.
TextDirection getTextDirection(String text) {
  return intl.Bidi.detectRtlDirectionality(text)
      ? TextDirection.rtl
      : TextDirection.ltr;
}

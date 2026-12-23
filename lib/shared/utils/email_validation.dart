bool looksLikeEmail(String value) =>
    RegExp(r'^[^\s@]+@[^\s@]+$').hasMatch(value);

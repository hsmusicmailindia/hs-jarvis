class VoiceClassifier {
  static String classify({required String lowest, required String highest}) {
    if (highest.contains("C5")) {
      return "Tenor";
    }

    if (highest.contains("A4")) {
      return "Baritone";
    }

    return "Developing Voice";
  }
}

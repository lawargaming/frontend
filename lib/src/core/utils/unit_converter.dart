/// Helper utility class to convert various measuring units into their base
/// equivalent units (grams for weight, milliliters for volume) for accurate 
/// raw material deduction algorithms.
class UnitConverter {
  /// Converts a given [value] in [unit] to its Base Unit (gram or ml).
  /// Supported weight units: 'kg', 'gram'.
  /// Supported volume units: 'liter', 'ml'.
  /// For units like 'pcs', 'pak', 'unit', the [value] is returned as is.
  static double toBaseUnit(double value, String unit) {
    final String normalizedUnit = unit.toLowerCase().trim();

    switch (normalizedUnit) {
      // Berat (Basis: gram)
      case 'kg':
        return value * 1000.0;
      case 'gram':
      case 'gr':
      case 'g':
        return value;

      // Volume (Basis: ml)
      case 'liter':
      case 'l':
        return value * 1000.0;
      case 'ml':
        return value;

      // Satuan Lain (Tidak dikonversi)
      case 'pcs':
      case 'pc':
      case 'pak':
      case 'pack':
      case 'unit':
      case 'buah':
        return value;

      default:
        // Jika format aneh, kembalikan nilai asal agar tidak crash.
        // POS akan tetap log warning di console jika kDebugMode true.
        return value;
    }
  }
}

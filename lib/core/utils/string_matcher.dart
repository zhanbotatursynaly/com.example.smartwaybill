/// Fuzzy string matching utilities for cargo document comparison
class StringMatcher {
  /// Levenshtein distance between two strings
  static int levenshtein(String a, String b) {
    a = a.toLowerCase().trim();
    b = b.toLowerCase().trim();
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    List<List<int>> dp = List.generate(
      a.length + 1,
      (i) => List.generate(b.length + 1, (j) => 0),
    );
    for (int i = 0; i <= a.length; i++) {
      dp[i][0] = i;
    }
    for (int j = 0; j <= b.length; j++) {
      dp[0][j] = j;
    }

    for (int i = 1; i <= a.length; i++) {
      for (int j = 1; j <= b.length; j++) {
        int cost = a[i - 1] == b[j - 1] ? 0 : 1;
        dp[i][j] = [
          dp[i - 1][j] + 1,
          dp[i][j - 1] + 1,
          dp[i - 1][j - 1] + cost,
        ].reduce((v, e) => v < e ? v : e);
      }
    }
    return dp[a.length][b.length];
  }

  /// Similarity percentage (0-100)
  static double similarity(String a, String b) {
    int dist = levenshtein(a, b);
    int maxLen = a.length > b.length ? a.length : b.length;
    if (maxLen == 0) return 100.0;
    return (1 - dist / maxLen) * 100;
  }

  /// Multilingual cargo name mapping
  static final Map<String, List<String>> cargoAliases = {
    'milk': ['молоко', 'сүт', 'milch', 'lait'],
    'wheat': ['пшеница', 'бидай', 'weizen', 'blé'],
    'oil': ['масло', 'май', 'öl', 'huile'],
    'sugar': ['сахар', 'қант', 'zucker', 'sucre'],
    'flour': ['мука', 'ұн', 'mehl', 'farine'],
    'meat': ['мясо', 'ет', 'fleisch', 'viande'],
    'cotton': ['хлопок', 'мақта', 'baumwolle', 'coton'],
    'coal': ['уголь', 'көмір', 'kohle', 'charbon'],
    'cement': ['цемент', 'цемент', 'zement', 'ciment'],
  };

  /// Check if two cargo names match (even across languages)
  static bool cargoNamesMatch(String a, String b) {
    if (similarity(a, b) >= 80) return true;
    
    String aLower = a.toLowerCase().trim();
    String bLower = b.toLowerCase().trim();
    
    for (var aliases in cargoAliases.values) {
      bool aInGroup = aliases.any((alias) => 
        alias.toLowerCase() == aLower || similarity(aLower, alias) >= 85);
      bool bInGroup = aliases.any((alias) => 
        alias.toLowerCase() == bLower || similarity(bLower, alias) >= 85);
      if (aInGroup && bInGroup) return true;
    }
    return false;
  }

  /// Normalize weight to kg
  static double normalizeToKg(double value, String unit) {
    switch (unit.toLowerCase().trim()) {
      case 'ton':
      case 'т':
      case 'tonne':
        return value * 1000;
      case 'g':
      case 'гр':
        return value / 1000;
      default:
        return value; // assume kg
    }
  }

  /// Check if weights match within tolerance
  static bool weightsMatch(double w1, String u1, double w2, String u2, {double tolerancePercent = 2.0}) {
    double kg1 = normalizeToKg(w1, u1);
    double kg2 = normalizeToKg(w2, u2);
    if (kg1 == 0 && kg2 == 0) return true;
    double maxVal = kg1 > kg2 ? kg1 : kg2;
    double diff = (kg1 - kg2).abs();
    return (diff / maxVal) * 100 <= tolerancePercent;
  }
}

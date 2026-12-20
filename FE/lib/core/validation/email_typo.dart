import 'dart:math' as math;

abstract final class EmailTypo {
  static const _knownValid = {
    ..._popularSet,
    'mail.com',
    'me.com',
    'mac.com',
    'live.com',
    'msn.com',
    'gmx.com',
    'proton.me',
    'protonmail.com',
    'yahoo.co.kr',
    'hanmail.com',
  };

  static const _popularSet = {
    'gmail.com',
    'naver.com',
    'daum.net',
    'hanmail.net',
    'kakao.com',
    'nate.com',
    'icloud.com',
    'outlook.com',
    'hotmail.com',
    'yahoo.com',
  };

  static String? suggest(String input) {
    final email = input.trim().toLowerCase();
    final at = email.lastIndexOf('@');
    if (at <= 0 || at == email.length - 1) return null;
    final local = email.substring(0, at);
    final domain = email.substring(at + 1);
    if (domain.length < 4 || _knownValid.contains(domain)) return null;
    String? best;
    var bestDistance = 1 << 30;
    for (final candidate in _popularSet) {
      final d = _distance(domain, candidate);
      if (d < bestDistance) {
        bestDistance = d;
        best = candidate;
      }
    }
    final limit = best!.length >= 9 ? 2 : 1;
    return bestDistance <= limit ? '$local@$best' : null;
  }

  static int _distance(String a, String b) {
    final rows = List.generate(a.length + 1, (_) => List.filled(b.length + 1, 0));
    for (var i = 0; i <= a.length; i++) {
      rows[i][0] = i;
    }
    for (var j = 0; j <= b.length; j++) {
      rows[0][j] = j;
    }
    for (var i = 1; i <= a.length; i++) {
      for (var j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        var v = math.min(
          math.min(rows[i - 1][j] + 1, rows[i][j - 1] + 1),
          rows[i - 1][j - 1] + cost,
        );
        if (i > 1 &&
            j > 1 &&
            a[i - 1] == b[j - 2] &&
            a[i - 2] == b[j - 1]) {
          v = math.min(v, rows[i - 2][j - 2] + 1);
        }
        rows[i][j] = v;
      }
    }
    return rows[a.length][b.length];
  }
}

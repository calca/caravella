/// A way a person of the group gets paid (#876): their PayPal.me, Revolut
/// tag, Satispay phone number or IBAN. Caravella never moves money: it opens
/// the link or copies the details, and puts them in the reminder.
enum PayoutKind {
  paypal('PayPal'),
  revolut('Revolut'),
  satispay('Satispay'),
  iban('IBAN');

  /// The service's own name, the same in every language.
  final String label;

  const PayoutKind(this.label);

  static PayoutKind? parse(Object? name) =>
      PayoutKind.values.where((k) => k.name == name).firstOrNull;
}

/// One way to pay a person: [kind] and its [value] as stored — the PayPal.me
/// or Revolut name, the phone number, the IBAN without spaces — always
/// through [Payout.parse], so it's valid.
class Payout {
  final PayoutKind kind;
  final String value;

  const Payout._(this.kind, this.value);

  /// [input] as typed or pasted (a whole link, "@anna", "IT60 X054 …")
  /// for [kind]; null when it isn't one.
  static Payout? parse(PayoutKind kind, String input) {
    final value = switch (kind) {
      PayoutKind.paypal => _name(input, const [
        'paypal.me/',
        'paypal.com/paypalme/',
      ], RegExp(r'^[A-Za-z0-9]{1,20}$')),
      PayoutKind.revolut => _name(input, const [
        'revolut.me/',
      ], RegExp(r'^[A-Za-z0-9._-]{2,32}$')),
      PayoutKind.satispay => _phone(input),
      PayoutKind.iban => _iban(input),
    };
    return value == null ? null : Payout._(kind, value);
  }

  static Payout? fromJson(Object? json) {
    if (json is! Map) return null;
    final kind = PayoutKind.parse(json['kind']);
    final value = json['value'];
    return kind == null || value is! String ? null : parse(kind, value);
  }

  Map<String, dynamic> toJson() => {'kind': kind.name, 'value': value};

  /// How it's shown: "paypal.me/annarossi", "@anna", the phone number, the
  /// IBAN in groups of four.
  String get display => switch (kind) {
    PayoutKind.paypal => 'paypal.me/$value',
    PayoutKind.revolut => '@$value',
    PayoutKind.satispay => value,
    PayoutKind.iban => _groupsOfFour(value),
  };

  /// The page that pays, or null for the ones to copy (Satispay has no
  /// public link, an IBAN goes in the bank's app). PayPal.me takes the
  /// amount, with [currencyCode] when the group has an ISO one; Revolut
  /// opens the profile, where the amount is typed.
  Uri? link({double? amount, String? currencyCode}) => switch (kind) {
    PayoutKind.paypal => Uri.https(
      'paypal.me',
      [
        value,
        if (amount != null && amount > 0)
          amount.toStringAsFixed(2) +
              (currencyCode != null &&
                      RegExp(r'^[A-Z]{3}$').hasMatch(currencyCode)
                  ? currencyCode
                  : ''),
      ].join('/'),
    ),
    PayoutKind.revolut => Uri.https('revolut.me', value),
    PayoutKind.satispay || PayoutKind.iban => null,
  };

  /// Its line in a reminder: the link with the amount, or what to copy.
  /// [holder] names whose IBAN it is.
  String reminderLine({
    double? amount,
    String? currencyCode,
    required String holder,
  }) {
    final link = this.link(amount: amount, currencyCode: currencyCode);
    return switch (kind) {
      PayoutKind.iban => '${kind.label}: $display ($holder)',
      _ when link != null =>
        '${kind.label}: ${link.toString().replaceFirst('https://', '')}',
      _ => '${kind.label}: $display',
    };
  }

  @override
  bool operator ==(Object other) =>
      other is Payout && other.kind == kind && other.value == value;

  @override
  int get hashCode => Object.hash(kind, value);

  @override
  String toString() => 'Payout(${kind.name}: $value)';

  /// A name, with a pasted link's host and path, an "@" and any trailing
  /// path ("/42EUR") taken off.
  static String? _name(String input, List<String> prefixes, RegExp valid) {
    var s = input.trim().replaceFirst(RegExp(r'^https?://'), '');
    s = s.replaceFirst(RegExp(r'^www\.'), '');
    for (final p in prefixes) {
      if (s.toLowerCase().startsWith(p)) s = s.substring(p.length);
    }
    s = s.replaceFirst(RegExp(r'^@'), '').split(RegExp(r'[/?#]')).first;
    return valid.hasMatch(s) ? s : null;
  }

  /// A phone number: digits, an optional leading "+", 6 to 15 digits.
  static String? _phone(String input) {
    final s = input.trim().replaceAll(RegExp(r'[\s().-]'), '');
    return RegExp(r'^\+?\d{6,15}$').hasMatch(s) ? s : null;
  }

  /// An IBAN: country, check digits and account, whose check digits add up
  /// (ISO 13616, mod 97).
  static String? _iban(String input) {
    final s = input.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();
    if (!RegExp(r'^[A-Z]{2}\d{2}[A-Z0-9]{11,30}$').hasMatch(s)) return null;
    final moved = s.substring(4) + s.substring(0, 4);
    var rest = 0;
    for (final unit in moved.codeUnits) {
      final digits = unit >= 65 ? '${unit - 55}' : String.fromCharCode(unit);
      for (final d in digits.codeUnits) {
        rest = (rest * 10 + d - 48) % 97;
      }
    }
    return rest == 1 ? s : null;
  }

  static String _groupsOfFour(String s) => [
    for (var i = 0; i < s.length; i += 4)
      s.substring(i, i + 4 > s.length ? s.length : i + 4),
  ].join(' ');
}

/// The `payouts` of a group as JSON: participant id → their ways; unreadable
/// entries are left out.
Map<String, List<Payout>> payoutsFromJson(Object? json) {
  if (json is! Map) return const {};
  return {
    for (final MapEntry(:key, :value) in json.entries)
      if (key is String && value is List)
        if ([for (final p in value) ?Payout.fromJson(p)] case final list
            when list.isNotEmpty)
          key: list,
  };
}

Map<String, dynamic> payoutsToJson(Map<String, List<Payout>> payouts) => {
  for (final MapEntry(:key, :value) in payouts.entries)
    if (value.isNotEmpty) key: [for (final p in value) p.toJson()],
};

/// Fixed choices used across the app. Stored in the database by [Enum.name].
library;

T enumFromName<T extends Enum>(List<T> values, String? name, T fallback) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}

enum Fulfillment {
  delivery('Delivery'),
  pickup('Pick-up');

  const Fulfillment(this.label);
  final String label;
}

/// Where the pig comes from.
enum PigSource {
  /// The customer brings their own pig; we only cook it.
  own("Customer's own pig"),

  /// The customer buys the pig from us.
  ours('Pig from us');

  const PigSource(this.label);
  final String label;
}

/// How the lamang-loob (internal organs) are cooked.
enum OrganStyle {
  fried('Fried'),
  bopis('Bopis'),
  none('None');

  const OrganStyle(this.label);
  final String label;
}

enum OrderStatus {
  pending('Pending'),
  cooking('Cooking'),
  ready('Ready'),
  done('Done'),
  cancelled('Cancelled');

  const OrderStatus(this.label);
  final String label;

  bool get isActive =>
      this == pending || this == cooking || this == ready;

  /// The next step in the normal flow, or null when there is none.
  OrderStatus? get next => switch (this) {
        pending => cooking,
        cooking => ready,
        ready => done,
        _ => null,
      };

  static const activeNames = ['pending', 'cooking', 'ready'];
  static const historyNames = ['done', 'cancelled'];
}

enum Dessert {
  cassava('Cassava'),
  kutsinta('Kutsinta'),
  puto('Puto'),
  maja('Maja');

  const Dessert(this.label);
  final String label;
}

enum TimerStatus {
  scheduled('Scheduled'),
  running('Cooking'),
  paused('Paused'),
  finished('Finished');

  const TimerStatus(this.label);
  final String label;
}

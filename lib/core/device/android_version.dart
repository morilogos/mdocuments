final class AndroidVersion {
  const AndroidVersion(this.sdk, {this.release});

  static const nougat = AndroidVersion(24);
  static const nougatMr1 = AndroidVersion(25);
  static const oreo = AndroidVersion(26);
  static const tiramisu = AndroidVersion(33);

  static const _names = {
    24: '7.0',
    25: '7.1',
    26: '8.0',
    27: '8.1',
    28: '9',
    29: '10',
    30: '11',
    31: '12',
    32: '12L',
    33: '13',
    34: '14',
    35: '15',
    36: '16',
  };

  final int sdk;
  final String? release;

  String get name => release ?? _names[sdk] ?? '$sdk';

  bool supports(AndroidVersion required) => sdk >= required.sdk;

  @override
  bool operator ==(Object other) =>
      other is AndroidVersion && other.sdk == sdk && other.release == release;

  @override
  int get hashCode => Object.hash(sdk, release);
}

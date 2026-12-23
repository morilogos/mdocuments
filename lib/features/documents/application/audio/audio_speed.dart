enum AudioSpeed {
  half(0.5),
  threeQuarters(0.75),
  normal(1.0),
  quarterFaster(1.25),
  halfFaster(1.5),
  twice(2.0),
  twiceAndHalf(2.5),
  triple(3.0);

  const AudioSpeed(this.rate);

  final double rate;

  static AudioSpeed of(double? rate) =>
      values.where((speed) => speed.rate == rate).firstOrNull ?? normal;
}

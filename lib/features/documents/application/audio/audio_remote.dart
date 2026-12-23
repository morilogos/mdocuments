abstract interface class AudioRemote {
  Future<void> play();

  Future<void> pause();

  Future<void> seekTo(Duration target);

  Future<void> seekBy(Duration delta);

  Future<void> stop();
}

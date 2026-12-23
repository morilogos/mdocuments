final class VulkanVersion implements Comparable<VulkanVersion> {
  const VulkanVersion(this.major, this.minor);

  factory VulkanVersion.decode(int encoded) =>
      VulkanVersion(encoded >> 22, (encoded >> 12) & 0x3ff);

  static const none = VulkanVersion(0, 0);
  static const impellerMinimum = VulkanVersion(1, 1);

  final int major;
  final int minor;

  bool operator <(VulkanVersion other) => compareTo(other) < 0;

  @override
  int compareTo(VulkanVersion other) => major != other.major
      ? major.compareTo(other.major)
      : minor.compareTo(other.minor);

  @override
  bool operator ==(Object other) =>
      other is VulkanVersion && other.major == major && other.minor == minor;

  @override
  int get hashCode => Object.hash(major, minor);

  @override
  String toString() => '$major.$minor';
}

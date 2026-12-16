/// 01:05:30 si hay horas, 05:30 si no.
String formatDuration(Duration d) {
  final int totalSeconds = d.inSeconds;
  final int hours = totalSeconds ~/ 3600;
  final String mm = ((totalSeconds % 3600) ~/ 60).toString().padLeft(2, '0');
  final String ss = (totalSeconds % 60).toString().padLeft(2, '0');
  if (hours > 0) {
    return '${hours.toString().padLeft(2, '0')}:$mm:$ss';
  }
  return '$mm:$ss';
}

/// Redondea "hacia arriba" al segundo, para que al arrancar se vea 01:00
/// y no 00:59.
Duration ceilToSecond(Duration d) {
  if (d <= Duration.zero) return Duration.zero;
  return Duration(seconds: (d.inMilliseconds / 1000).ceil());
}

/// Formato humano corto: "1 h 05 min", "3 min", "45 s".
String describeDuration(Duration d) {
  final List<String> parts = <String>[];
  final int h = d.inHours;
  final int m = d.inMinutes.remainder(60);
  final int s = d.inSeconds.remainder(60);
  if (h > 0) parts.add('$h h');
  if (m > 0) parts.add('$m min');
  if (s > 0 || parts.isEmpty) parts.add('$s s');
  return parts.join(' ');
}
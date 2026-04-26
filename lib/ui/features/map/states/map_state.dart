class MapState {
  final bool fullyLoaded;

  MapState({this.fullyLoaded = false});

  MapState copy({bool? fullyLoaded}) {
    return MapState(
      fullyLoaded: fullyLoaded ?? this.fullyLoaded,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MapState &&
          runtimeType == other.runtimeType &&
          fullyLoaded == other.fullyLoaded;

  @override
  int get hashCode => fullyLoaded.hashCode;
}

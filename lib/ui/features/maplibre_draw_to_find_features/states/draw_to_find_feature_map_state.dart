class DrawToFindFeatureMapState {
  final bool fullyLoaded;

  DrawToFindFeatureMapState({this.fullyLoaded = false});

  DrawToFindFeatureMapState copy({bool? fullyLoaded}) {
    return DrawToFindFeatureMapState(
      fullyLoaded: fullyLoaded ?? this.fullyLoaded,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DrawToFindFeatureMapState &&
          runtimeType == other.runtimeType &&
          fullyLoaded == other.fullyLoaded;

  @override
  int get hashCode => fullyLoaded.hashCode;
}

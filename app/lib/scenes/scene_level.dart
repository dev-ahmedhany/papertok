// The newest scene catalog level this app can draw; sent as `sv=` so the server downgrades scenes we cannot
// draw. It comes from the generated catalog (python tool/gen_catalog.py): level 3 = first public build 1.0.0+3.
export 'catalog.g.dart' show kSceneLevel;

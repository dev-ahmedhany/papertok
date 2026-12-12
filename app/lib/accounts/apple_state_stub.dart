/// Where the web Apple flow keeps its `state` between leaving and coming back.
/// Off the web there is nothing to survive, so memory is enough.
String? _state;
void saveAppleState(String state) => _state = state;
String? readAppleState() => _state;
void clearAppleState() => _state = null;

{{flutter_js}}
{{flutter_build_config}}

// The static splash in index.html stays until Flutter has drawn its first frame.
function removeSplash() {
  var s = document.getElementById('splash');
  if (s) s.remove();
}
window.addEventListener('flutter-first-frame', removeSplash);
setTimeout(removeSplash, 20000); // safety net: never leave it covering the app

_flutter.loader.load({
  onEntrypointLoaded: async function (engineInitializer) {
    const appRunner = await engineInitializer.initializeEngine();
    await appRunner.runApp();
  },
});

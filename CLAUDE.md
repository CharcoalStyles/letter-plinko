# Notes for Claude

- Before pushing anything, build a debug HTML5 version and play a normal game in a browser to check it doesn't crash (Aaron's rule). See "Before pushing: play it in a browser" in README.md.
- Haxe libraries come from lib.haxe.org (its downloads are on haxelib-files.haxe.org). If `haxelib install` fails with `host_resolve` behind a proxy, download the zip with curl from `https://lib.haxe.org/p/<lib>/<version>/download/` and run `haxelib install <file>.zip`. Versions to match are in `.github/workflows/build.yml`.

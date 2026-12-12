#!/bin/zsh
set -eu
cd "${0:A:h}"
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
if [[ -z "${GEMINI_API_KEY:-}" ]]; then
  if [[ "${1:-}" == "--renovar" ]] || ! /usr/bin/security find-generic-password -s Amauta.Gemini -a amauta >/dev/null 2>&1; then
    print 'Pega la nueva clave de Gemini en el aviso de contraseña. Pulsa Enter y repite para confirmar. La clave queda en el Llavero de tu Mac.'
    /usr/bin/security add-generic-password -U -s Amauta.Gemini -a amauta -w
  fi
fi
if [[ ! -f build/web/main.dart.js || ! -f .dart_tool/package_config.json ]] || [[ -n "$(find lib web assets pubspec.yaml -newer build/web/main.dart.js -print -quit)" ]]; then
  flutter build web
fi
if [[ "${1:-}" == "--compartir" ]]; then
  exec dart run bin/amauta.dart --compartir
fi
url="http://localhost:52500"
if curl -fsS --max-time 3 "$url/api/estado" 2>/dev/null | grep -q '"amauta":true'; then
  open "$url"
  exit 0
fi
if lsof -nP -iTCP:52500 -sTCP:LISTEN >/dev/null; then
  print 'Cierra el servidor anterior con q en su terminal y vuelve a abrir Amauta.'
  exit 1
fi
( for intento in {1..45}; do
    if curl -fsS --max-time 2 "$url/" >/dev/null 2>&1; then
      open "$url"
      exit 0
    fi
    sleep 1
  done ) &
exec dart run bin/amauta.dart

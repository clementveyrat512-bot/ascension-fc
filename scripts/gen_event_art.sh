#!/bin/bash
# Génère les illustrations des nouveaux événements (style Pixar, bleu roi et or) et les installe dans l'asset catalog.
set -u
OUT="${TMPDIR:-/tmp}/evart"; mkdir -p "$OUT"
CAT="ios-pitch-to-pro/AscensionFC/Assets.xcassets"
STYLE="Pixar-style 3D animated movie illustration, vertical portrait, cinematic warm lighting, rich royal blue and gold color palette, expressive friendly characters. The hero is a teenage footballer with curly brown hair and freckles wearing a royal blue and gold football kit with no logos or text. Scene: "
gen() {
  id="$1"; scene="$2"
  [ -f "$CAT/event_$id.imageset/event_$id.jpg" ] && exit 0
  rork ai image "$STYLE$scene" --size 768x1024 --name "ev_$id" -o "$OUT/" >/dev/null 2>&1
  f=$(ls "$OUT"/ev_$id*.png 2>/dev/null | head -1)
  [ -z "$f" ] && f=$(ls "$OUT"/ev_$id* 2>/dev/null | head -1)
  [ -z "$f" ] && { echo "FAIL $id"; exit 1; }
  d="$CAT/event_$id.imageset"; mkdir -p "$d"
  ffmpeg -y -loglevel error -i "$f" -vf "scale=720:960:force_original_aspect_ratio=increase,crop=720:960" -q:v 4 "$d/event_$id.jpg"
  printf '{"images":[{"filename":"event_%s.jpg","idiom":"universal"}],"info":{"author":"xcode","version":1}}\n' "$id" > "$d/Contents.json"
  echo "OK $id"
}
export -f gen; export OUT CAT STYLE
while IFS='|' read -r id scene; do printf '%s\0%s\0' "$id" "$scene"; done <<'LIST' | xargs -0 -n2 -P6 bash -c 'gen "$0" "$1"'
101|a physiotherapist helping the footballer with knee rehabilitation exercises using a resistance band in a modern blue clinic
102|a friendly club doctor showing a knee scan on a tablet to the footballer sitting on an exam table
103|teammates visiting the injured footballer who sits with a leg brace and crutches, holding a get-well card signed by everyone
104|the footballer on crutches in the stadium stands wearing a club scarf, watching the match under floodlights with a wistful smile
105|the footballer sitting on the substitutes bench with a towel on shoulders, looking hopefully at the pitch during a match
106|the footballer in a small new apartment on a video call with his smiling family on a phone, boxes still packed, a big city skyline through the window
107|the footballer at a desk taking a language lesson with a cheerful tutor, flashcards and a notebook, foreign city outside
108|the footballer entering a brand new locker room with his jersey hanging on a locker and curious teammates greeting him
109|the footballer and a teammate walking through a beautiful old European city street with cafes, a tour of his new city
110|the footballer reading newspapers with harsh headlines in a dim room, looking worried, a phone buzzing with notifications
111|the team captain with a hand on the footballer's shoulder giving encouraging advice in the stadium tunnel
112|the footballer and a smart agent at a cafe table with folders and a tablet discussing the future, golden afternoon light
113|a crowd of reporters with microphones and phones around the footballer outside the training center, transfer rumors
114|the footballer and a coach watching a referee decision replay on a large screen in a video analysis room
115|teammates laughing and playfully pranking each other in the locker room, water bottles and towels flying
116|teammates celebrating a surprise birthday for the footballer with a cake with candles in the locker room
117|the footballer speaking to a reporter in the mixed zone after a match, microphones, sponsor boards without text
118|the footballer juggling a ball in a street while a friend films with a phone, urban sunset, kids watching
119|the footballer and teammates playing video games on a big sofa with controllers, laughing, blue neon lights
120|the footballer playing a charity match with happy kids on a small pitch at golden hour
121|the footballer visiting a school classroom, kids with raised hands around him, signing a ball
122|the footballer opening a box of brand new gold and blue football boots with a delighted face
123|the footballer sharing a barbecue picnic with supporters in club colors on a sunny day
124|the footballer running alone on a track at sunrise with mist over the training pitch
125|the exhausted footballer sitting on a bench with head down and a water bottle, tired eyes, soft dim light
126|the team sharing a big dinner at a long table with pasta and salad, laughing together
127|the young footballer studying homework at a desk with a football kit hanging on the chair and a ball under the desk
128|the footballer doing a yoga stretch on a mat with a calm instructor in a bright studio
129|the footballer taking a penalty kick with a goalkeeper diving, stadium floodlights, tense moment
130|an opposing player provoking the footballer in the stadium tunnel while the footballer stays calm and a referee watches
LIST
echo DONE

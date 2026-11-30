#!/bin/sh
# Renders an exercise's recipe for review into build/animation with
# forge_motion's preview.sh: a sheet (or loop) for the correct form and one
# per mistake, its main and secondary muscles coloured.
#   tool/animation/preview.sh <exercise id> [keys|loop|hands] [male|female]
# hands: the key poses with the left hand close up, to check the grip. In
# place of the id, a recipe file is drawn with the kits.json of the folder
# above it and no muscles: forge_motion's fixtures (`python3
# tool/animation/forge.py` prints its tools, the fixtures are ../test/fixtures).
set -e
cd "$(dirname "$0")/../.."
name=$1 mode=${2:-keys} body=${3:-male}
out=build/animation
tools=$(python3 tool/animation/forge.py)
blender=${BLENDER:-/Applications/Blender.app/Contents/MacOS/Blender}
mkdir -p $out
[ -f $out/rig_$body.npz ] || $blender -b --python tool/animation/rig.py -- assets/models/body_$body.glb $out/rig_$body.npz | grep -E "welded|Error"
case $name in
  *.json) recipe=$name kits=$(dirname "$(dirname "$name")")/kits.json main="" secondary="" ;;
  *)
    recipe=content/animations/$name.json kits=content/animations/_kits.json
    muscles() { (cd tool/animation && python3 -c "import forge; print(','.join(forge.catalogue()['$name']['$1']))"); }
    main=$(muscles mainMuscles)
    secondary=$(muscles secondaryMuscles)
    ;;
esac
BLENDER=$blender sh "$tools/preview.sh" $out/rig_$body.npz "$recipe" "$kits" tool/animation/look.json $out $mode "$main" "$secondary"

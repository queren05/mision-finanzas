#!/bin/bash
# ver.sh <tipo> [vistas...] : render de revisión
A=~/shrimp-arte; T=$1; shift; rm -f $A/ver_*.png
$A/blender/blender -b --python "$(dirname "$0")/ver.py" -- $A/${T}_alta.npz $A/ver.png "$@" 2>&1 | grep -E "Error|Traceback|line [0-9]"
$A/v/bin/python -c "
import glob
from PIL import Image
l=[Image.open(p).convert('RGB') for p in sorted(glob.glob('$A/ver_*.png'))];w,h=l[0].size;o=Image.new('RGB',(w*len(l),h));[o.paste(x,(w*i,0)) for i,x in enumerate(l)];o.save('$A/ver.png')"

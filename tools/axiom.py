"""Pack the complete offline AXIOM player. Requires zopfli==0.2.3.post1."""

from pathlib import Path
from zopfli.zlib import compress

disk = Path("docs/disks/axiom.wasm").read_bytes()
compressed = compress(disk, numiterations=275)

# Store the entire zlib stream as one base-93 integer. The alphabet contains
# every printable ASCII character except the JS string delimiter and escape.
# The 0x78 zlib header guarantees an even number of hex digits on decoding.
alphabet = "".join(chr(i) for i in range(32, 127) if i not in (34, 92))
value = int.from_bytes(compressed, "big")
digits = []
while value:
    value, digit = divmod(value, len(alphabet))
    digits.append(alphabet[digit])
payload = "".join(reversed(digits))
if "</script" in payload.lower() or "<!--" in payload:
    raise SystemExit("Unsafe HTML delimiter in payload. Try a different iteration count.")

# Decode with BigInt, then pass the bytes to the built-in zlib decompressor.
# Draw a still before the first gesture. Tapping toggles the audio context
# and the Play button. The same clock drives the picture, including on resume.
# Listen on the root element. Firefox can send taps on the margins to
# <html> directly, while WebKit needs a listener on an actual element.
# After copying the channels in reverse order, j is -1. Reuse n for
# the audio clock origin. Give a waking device 30 draws at time zero
# before advancing silently. A brief startup delay then keeps the title
# still instead of starting the fade twice.
page = (
    "<html id=g><meta name=viewport content=width=device-width><title>AXIOM</title>"
    "<body bgcolor=0><center>"
    "<canvas id=c height=200 "
    "style=position:fixed;inset:0;margin:auto;width:min(100vw,150dvh)></canvas>"
    "<button id=h style='position:relative;background:#fb7;padding:14px;font:bold 16px monospace'>PLAY</button>"
    "<script type=module>"
    f'let n=0n,j,R=Response;for(j of"{payload}")n=n*93n+BigInt((j=j.charCodeAt())-32-(j>34)-(j>92));'
    "let{m,v,a}=(await WebAssembly.instantiate("
    "await new R(new R(Uint8Array.from(n.toString(16).match(/../g),x=>'0x'+x)).body"
    ".pipeThrough(new DecompressionStream('deflate'))).arrayBuffer())).instance.exports,"
    "b=m.buffer,d=t=>{v(t,300,200);"
    "c.getContext('2d').putImageData(new ImageData(new Uint8ClampedArray(b,1024,240000),300),0,0)};"
    "d(2);g.onclick=()=>{h.hidden=1;"
    "let x=new AudioContext,s=x.createBufferSource(),l=3<<20,"
    "p=s.buffer=x.createBuffer(2,l,32768);a();"
    "for(j=2;j--;)p.copyToChannel(new Float32Array(b,8+12*j<<20,l),j);"
    "s.loop=1;s.connect(x.destination);n=x.currentTime;s.start();"
    "g.onclick=()=>(h.hidden^=1)?x.resume():x.suspend();"
    "setInterval(()=>h.hidden&&d((x.currentTime-n||++j>30&&(j-30)/30)%96),33)}"
    "</script>\n"
).encode("ascii")

print(f"AXIOM · {len(disk)} bytes as Wasm · {len(page)} bytes as HTML")
if max(len(disk), len(page)) > 4000:
    raise SystemExit("AXIOM exceeds 4,000 bytes")
Path("docs/disks/axiom.html").write_bytes(page)

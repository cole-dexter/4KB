"""Pack the complete offline AXIOM player. Requires zopfli==0.2.3.post1."""

from base64 import b64encode
from pathlib import Path
from zopfli.zlib import compress

disk = Path("docs/disks/axiom.wasm").read_bytes()
payload = b64encode(compress(disk, numiterations=15)).decode("ascii")

# An inline module permits top-level await. The data URL decodes the Base64
# without a loop and DecompressionStream is built into modern browsers.
# Draw a still before the gesture so audio can start on the first click.
# Using the audio clock keeps the picture in sync even on slower machines.
page = (
    "<meta name=viewport content=width=device-width><body bgcolor=black><center>"
    "<canvas id=c height=200 "
    "style=position:fixed;inset:0;margin:auto;width:min(100vw,150dvh);z-index:-1></canvas>"
    "<button id=h><p>START</p></button>"
    "<script type=module>"
    "let{m,v,a}=(await WebAssembly.instantiate("
    f"await new Response((await fetch('data:;base64,{payload}')).body"
    ".pipeThrough(new DecompressionStream('deflate'))).arrayBuffer())).instance.exports,"
    "b=m.buffer,d=t=>{v(t,300,200);"
    "c.getContext('2d').putImageData(new ImageData(new Uint8ClampedArray(b,1024,240000),300),0,0)};"
    "d(2);onclick=()=>{onclick=h.remove();"
    "let x=new AudioContext,s=x.createBufferSource(),l=3<<20,"
    "p=s.buffer=x.createBuffer(2,l,32768);a();"
    "for(let i of [0,1])p.copyToChannel(new Float32Array(b,8+12*i<<20,l),i);"
    "s.loop=1;s.connect(x.destination);let t=x.currentTime;s.start();"
    "setInterval(()=>d((x.currentTime-t)%96),33)}"
    "</script>\n"
).encode("ascii")

print(f"AXIOM · {len(disk)} bytes as Wasm · {len(page)} bytes as HTML")
if max(len(disk), len(page)) > 4000:
    raise SystemExit("AXIOM exceeds 4,000 bytes")
Path("docs/disks/axiom.html").write_bytes(page)

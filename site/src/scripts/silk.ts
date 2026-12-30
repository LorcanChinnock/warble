import { silks } from '../data/silks';
import type { Wall } from '../lib/art';

const pictureShape = 1.6;
const sharpest = 2;
const widest = 1500;
const checkEvery = 30;
const longestFrame = 0.05;
const easeTime = 0.45;
const pushRise = 0.3;
const pushFall = 0.8;
const restSpeed = 0.004;
const waveStart = 0.4;
const waveSpeed = 0.5;
const waveGrowth = 0.35;
const waveEnd = 1.75;
const hurry = 4;

const cover = `#version 300 es
void main(){vec2 v=vec2(gl_VertexID%2*4-1,gl_VertexID/2*4-1);gl_Position=vec4(v,0,1);}`;
const paint = `#version 300 es
precision highp float; out vec4 o; uniform vec2 size, reach; uniform float seed, scale, flow, wave, oldGloss, newGloss; uniform vec3 oldColours[5], newColours[5];
float hash(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*f*(f*(f*6.-15.)+10.);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);}
float field(vec2 p){
  vec2 q=vec2(n(p*.55+seed+flow*vec2(.31,.12)),n(p*.55+seed+7.3+flow*vec2(-.17,.26)));
  vec2 s=p+(q-.5)*2.2;
  float a=dot(s,vec2(.42,.91))*1.55+1.1*n(s*.5+seed*2.+flow*vec2(.11,-.09))+flow*.10;
  return (sin(a*2.4)+.42*sin(a*5.1+1.7*q.x*6.)+.10*sin(a*11.+q.y*9.))*.5;
}
vec3 ramp(vec3 k[5],float t){t=clamp(t,0.,1.)*4.;vec3 c=k[0];c=mix(c,k[1],smoothstep(0.,1.,t));c=mix(c,k[2],smoothstep(1.,2.,t));c=mix(c,k[3],smoothstep(2.,3.,t));return mix(c,k[4],smoothstep(3.,4.,t));}
void main(){
  vec2 at=(gl_FragCoord.xy/size-.5)*reach;
  vec2 fromNotch=at-vec2(0.,.5); float d0=length(fromNotch);
  float ring=wave<0.?0.:exp(-pow((d0-wave)/.17,2.))*smoothstep(.4,.6,wave)*(1.-smoothstep(.5,1.5,wave));
  vec2 p=at*scale; p-=normalize(fromNotch+1e-4)*ring*.055;
  float e=.006,h0=field(p),hx=field(p+vec2(e,0)),hy=field(p+vec2(0,e));
  vec3 N=normalize(vec3(-(hx-h0)/e*.42,-(hy-h0)/e*.42,1.));
  vec3 L=normalize(vec3(-.45,.75,.62)),L2=normalize(vec3(.8,-.25,.45)),V=vec3(0,0,1);
  float d=max(dot(N,L),0.),d2=max(dot(N,L2),0.);
  float sp=pow(max(dot(N,normalize(L+V)),0.),26.),rim=pow(1.-N.z,2.2);
  float h=.46+.34*h0+.28*n(p*.45+seed*3.)-.14+.10*at.y;
  float m=wave<0.?1.:1.-smoothstep(wave-.34,wave+.02,d0);
  vec3 k[5]; for(int i=0;i<5;i++)k[i]=mix(oldColours[i],newColours[i],m); float gloss=mix(oldGloss,newGloss,m);
  vec3 lit=ramp(k,h)*(.42+.74*d),shade=ramp(k,h-.34)*.62;
  vec3 c=mix(shade,lit,smoothstep(.12,.72,d))+ramp(k,h+.28)*d2*.30+ramp(k,h+.45)*rim*.34+vec3(1)*sp*gloss;
  c=c/(1.+.16*c); c=pow(c,vec3(.94)); c+=(hash(gl_FragCoord.xy*.731)-.5)*.02; o=vec4(c,1);
}`;

const channels = (wall: Wall) => silks[wall].colours.flatMap((code) => [0, 2, 4].map((i) => parseInt(code.slice(i, i + 2), 16) / 255));

async function build(gl: WebGL2RenderingContext) {
  const parallel = gl.getExtension('KHR_parallel_shader_compile');
  const program = gl.createProgram();
  for (const [type, source] of [[gl.VERTEX_SHADER, cover], [gl.FRAGMENT_SHADER, paint]] as const) {
    const shader = gl.createShader(type);
    if (!shader) return null;
    gl.shaderSource(shader, source);
    gl.compileShader(shader);
    gl.attachShader(program, shader);
  }
  gl.linkProgram(program);
  while (parallel && !gl.isContextLost() && !gl.getProgramParameter(program, parallel.COMPLETION_STATUS_KHR)) await new Promise((done) => setTimeout(done, checkEvery));
  return gl.getProgramParameter(program, gl.LINK_STATUS) ? program : null;
}

interface Options {
  opening: Wall;
  before: HTMLElement;
  fit: 'stretch' | 'cover';
  strength: number;
  ended?: () => void;
}

export async function mountSilk(screen: HTMLElement, { opening, before, fit, strength, ended }: Options) {
  const shape = screen.offsetWidth / screen.offsetHeight;
  const width = Math.min(widest, Math.round(screen.offsetWidth * Math.min(devicePixelRatio, sharpest)));
  const height = Math.round(width / shape);
  const canvas = Object.assign(document.createElement('canvas'), { className: 'silk', width, height });
  const gl = canvas.getContext('webgl2', { alpha: false, antialias: false, failIfMajorPerformanceCaveat: true });
  const program = gl && (await build(gl));
  if (!gl || !program) return null;
  gl.useProgram(program);
  const at = (name: string) => gl.getUniformLocation(program, name);
  const places = { flow: at('flow'), wave: at('wave'), oldColours: at('oldColours'), newColours: at('newColours'), oldGloss: at('oldGloss'), newGloss: at('newGloss') };
  gl.uniform2f(at('size'), width, height);
  if (fit === 'stretch') gl.uniform2f(at('reach'), pictureShape, 1);
  else gl.uniform2f(at('reach'), Math.min(shape, pictureShape), Math.min(1, pictureShape / shape));
  gl.uniform1f(at('seed'), silks[opening].seed);
  gl.uniform1f(at('scale'), silks[opening].scale);

  let flow = 0;
  let speed = 0;
  let sincePush = 0;
  let wave = -1;
  let waiting: Wall | undefined;
  let newest = opening;
  let frame = 0;
  let last = 0;
  let onScreen = true;

  const dress = (oldWall: Wall, newWall: Wall) => {
    gl.uniform3fv(places.oldColours, channels(oldWall));
    gl.uniform3fv(places.newColours, channels(newWall));
    gl.uniform1f(places.oldGloss, silks[oldWall].gloss);
    gl.uniform1f(places.newGloss, silks[newWall].gloss);
    newest = newWall;
  };
  const draw = () => {
    gl.uniform1f(places.flow, flow);
    gl.uniform1f(places.wave, wave);
    gl.drawArrays(gl.TRIANGLES, 0, 3);
  };
  const startWave = (wall: Wall) => {
    dress(newest, wall);
    wave = waveStart;
    sincePush = 0;
  };
  const move = (seconds: number) => {
    sincePush += seconds;
    const push = strength * (1 - Math.exp(-sincePush / pushRise)) * Math.exp(-sincePush / pushFall);
    speed += (push - speed) * Math.min(1, seconds / easeTime);
    flow += speed * seconds;
    if (wave >= 0) wave += seconds * (waveSpeed + wave * waveGrowth) * (waiting ? hurry : 1);
    if (wave > waveEnd) {
      wave = -1;
      if (waiting) startWave(waiting);
      waiting = undefined;
    }
    return wave >= 0 || sincePush < 1 || speed > restSpeed;
  };
  const tick = (time: number) => {
    const moving = move(Math.min(longestFrame, last ? (time - last) / 1000 : 0));
    draw();
    last = moving ? time : 0;
    frame = moving ? requestAnimationFrame(tick) : 0;
  };
  const go = () => {
    if (!frame && onScreen) frame = requestAnimationFrame(tick);
  };
  const stop = () => {
    cancelAnimationFrame(frame);
    frame = 0;
    last = 0;
  };

  const watcher = new IntersectionObserver((entries) => {
    onScreen = entries.at(-1)!.isIntersecting;
    if (onScreen) go();
    else stop();
  });
  const end = () => {
    stop();
    watcher.disconnect();
    canvas.remove();
    ended?.();
  };
  canvas.addEventListener('webglcontextlost', end, { once: true });

  dress(opening, opening);
  draw();
  before.before(canvas);
  watcher.observe(screen);
  return {
    end,
    change(wall: Wall) {
      if (wave >= 0) waiting = wall;
      else startWave(wall);
      go();
    },
  };
}

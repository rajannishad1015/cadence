#include <flutter/runtime_effect.glsl>
precision highp float;
uniform vec2 size;
uniform vec3 dial;
uniform vec4 sun; // x, y, dusk, midnight
uniform vec4 motion; // seconds, cloud offset, touch strength, touch radius
uniform vec2 contact;
uniform float scene;
uniform float morning;
uniform float cloudCover;
uniform sampler2D printMap;
uniform sampler2D clouds;
out vec4 fragColor;

void main(){
  vec2 uv = FlutterFragCoord().xy / size;
  vec2 p = uv * size;
  vec2 fromCenter = p - dial.xy;
  float radius = length(fromCenter);
  float t = motion.x;
  float gleam = 0.0;
  if(radius < dial.z) {
    vec2 normal = fromCenter / max(0.1,radius);
    float edge = smoothstep(0.90,1.0,radius/dial.z);
    float wave = length(p-contact)/dial.z - motion.w;
    float ring = max(0.0,1.0 - abs(wave)*7.0) * motion.z;
    p -= normal * (0.016 + 0.073*edge + 0.06*ring)*dial.z;
    float band = (fromCenter.x+fromCenter.y*.42)/dial.z-1.48*sin(.83*t);
    gleam = .12*exp(-band*band*13.)+0.38*ring + 0.19*edge*pow(abs(dot(normal,vec2(0.71,0.70))),4.0);
  }
  vec2 q = p/size * vec2(420.0,806.0);
  float n=sun.w;
  float dusk=sun.z;
  vec3 result=vec3(0.);
  // 0 Lake, 1 Garden, 2 Mountains, 3 Ocean, 4 Space
  if(scene>3.5 && scene<4.5){
    vec2 st=q/vec2(420.,806.);
    float gas=texture(clouds,vec2(.24*st.x+motion.y/1300.,.55*st.y+st.x*.21)).r;
    float distanceToBand=abs(st.y-st.x*.36-.37);
    result=mix(vec3(.074,.083,.22),vec3(.29,.15,.40),st.y)*(1.-.37*n);
    result+=exp(-distanceToBand*8.)*(vec3(.19,.18,.39)+vec3(.28,.13,.18)*gas);
    vec4 worlds=texture(printMap,st);
    vec3 daylight=mix(vec3(.28,.62,.88),vec3(.86,.84,.98),st.y);
    daylight=mix(daylight,vec3(.96,.74,.56),morning*.58);
    daylight=mix(daylight,vec3(.94,.44,.49),dusk*.78);
    result=mix(result,daylight,(1.-n)*.72)+vec3(.09,.055,.13)*gas*(1.-n);
    result+=vec3(.24,.28,.39)*gas*cloudCover;
    result=worlds.rgb*(1.-.15*n)+(1.-worlds.a)*result;
  }else if(q.y<432.0||scene>.5) {
    vec3 top=mix(vec3(103,191,234),vec3(255,213,161),morning);
    vec3 bottom=mix(vec3(231,249,245),vec3(255,233,190),morning);
    top=mix(mix(top,vec3(201,123,163),dusk),vec3(7,19,40),n);
    bottom=mix(mix(bottom,vec3(255,132,66),dusk),vec3(53,88,121),n);
    if(scene>.5&&scene<1.5)top=mix(top,vec3(252,194,196),.51*(1.-n));
    if(scene>1.5&&scene<2.5)top=mix(top,vec3(134,173,224),.67*(1.-n));
    if(scene>2.5)top=mix(top,vec3(69,187,202),.41*(1.-n));
    vec3 sky=mix(top,bottom,min(q.y/465.,1.))/255.0;
    float twilight=4.*n*(1.-n);
    sky+=twilight*mix(vec3(.035,-.025,.065),vec3(.13,.015,.055),morning);
    float dist=length(q-sun.xy);
    sky+=exp(-dist*.018)*(1.-n)*vec3(.46,.53,.67);
    sky=mix(sky,vec3(1.,.996,.88),(1.-smoothstep(35.,36.,dist))*(1.-n));
    float moon=length(q-vec2(361.,409.-64.*n));
    sky+=exp(-moon*.033)*n*vec3(.46,.35,.22);
    sky=mix(sky,vec3(1.,.95,.78),(1.-smoothstep(22.,23.,moon))*n);
    float c=texture(clouds,vec2((q.x+motion.y)/1200.,q.y/520.)).r;
    if(cloudCover>.001){
      float front=texture(clouds,vec2((780.-q.x-motion.y*.38)/900.,.09+q.y/690.)).r;
      sky=mix(sky,mix(vec3(.76,.83,.90),vec3(.12,.20,.31),n),cloudCover*front*.83);
      c=min(1.,c*(1.+cloudCover*.72));
    }
    result=mix(sky,mix(vec3(1.,.985,.91),vec3(1.,.925,.84),dusk*(1.-n)),c*(.43-.37*n));
  }
  if(scene>4.5 && scene<5.5 && q.y<447.) {
    float a=q.x*.013+t*.18;
    float stripe=q.y-(267.+57.*sin(a)+20.*cos(a*1.7));
    float rays=.68+.19*sin(q.x*.34+sin(t*.26))+.13*sin(q.x*.73);
    float ribbon=exp(-abs(stripe)*.017)*rays*(1.-smoothstep(346.,444.,q.y));
    result+=mix(vec3(.38,.17,.65),vec3(.05,.82,.56),.5+.5*sin(a*.6))*ribbon*(.27+.73*n);
  }
  if(scene>5.5) result+=vec3(.25,.045,.015)*smoothstep(0.,440.,q.y)*(.23+.77*n);
  if(scene>.5 && (scene<3.5 || scene>4.5)) {
    vec4 art=texture(printMap,q/vec2(420.,806.));
    vec3 tint=mix(mix(vec3(.98,1.,1.),vec3(1.06,.97,.84),morning),vec3(1.06,.78,.68),dusk);
    tint=mix(tint,vec3(.21,.37,.64),n);
    result=art.rgb*tint+result*(1.-art.a);
    if(scene>2.5 && scene<3.5 && q.y>483.){
      float depth=q.y-483.;
      float x=q.x;
      float band=sin(0.041*x+1.24*t+depth*.155)+sin(.092*x+.77*t-depth*.063);
      float ripples=.5+.5*sin(depth*.69-2.6*t+band*2.);
      float dx=(x-sun.x+6.*band)/(20.+depth*.35);
      float surf=1.-smoothstep(0.,.35,abs(sin(depth*.069-1.6*t+.45*band)));
      float cover=smoothstep(480.,503.,q.y)*(1.-smoothstep(674.,754.,q.y));
      result+=cover*(.065*surf+.065*ripples*ripples+exp(-dx*dx)*ripples*vec3(.51,.43,.24))*(1.-.39*n);
    }
    if((scene<1.5||scene>5.5) && q.y>554.){
      result+=.03*sin(q.y*.9+t+3.*sin(.04*q.x+t))*vec3(.66,.95,.89);
    }
  }else if(scene<.5 && q.y>193.) {
    vec2 coord=vec2(clamp(q.x/420.,.001,.999)*.5,(q.y-193.)/613.);
    vec3 land=texture(printMap,coord).rgb;
    float matte=max(smoothstep(0.,22.,220.-land.r*255.),smoothstep(410.,428.,q.y));
    vec3 night=vec3(dot(land,vec3(.06,.035,.04)),dot(land,vec3(.045,.26,.07)),dot(land,vec3(.06,.03,.55)))+vec3(4,11,24)/255.;
    land*=mix(vec3(.97,1.,1.),vec3(1.06,.97,.84),morning*(1.-n));
    land=mix(mix(land,land*vec3(1.05,.8,.69)+vec3(.051,0,.039),dusk),night,n);
    result=mix(result,land,matte);
    if(q.y>565.) {
      float y=q.y-565.;
      float dx=(sun.x-q.x+sin(t)*5.+5.*sin(.67*y+t*3.))/(13.+y*.32);
      float shimmer=sin(y*1.9+3.*t);
      float water=smoothstep(65.+y*.48,82.+y*.5,q.x);
      result+=water*exp(-dx*dx)*(.15+.65*shimmer*shimmer)*mix(vec3(1.,.70,.37),vec3(.68,.52,.25),n)*(.55+.45*dusk*(1.-n));
    }
  }
  fragColor=vec4(min(result+gleam,vec3(1.)),1.);
}

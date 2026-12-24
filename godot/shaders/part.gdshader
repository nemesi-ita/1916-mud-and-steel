shader_type particles;
// particelle emesse una a una dal gioco: CUSTOM in ingresso = dimensione iniziale, finale, durata, opacita'
uniform float grav=0.0;uniform float drag=1.0;uniform float grow=.5;uniform bool stretch=false;
float r1(uint s){s=(s^61u)^(s>>16u);s*=9u;s=s^(s>>4u);s*=0x27d4eb2du;s=s^(s>>15u);return float(s)/4294967296.0;}
void start(){USERDATA2=CUSTOM;USERDATA1=vec4(0.0,r1(RANDOM_SEED+NUMBER)*6.283,floor(r1(NUMBER+77u)*16.0),(r1(NUMBER*3u+9u)-.5)*1.4);}
void process(){USERDATA1.x+=DELTA;float u=USERDATA1.x/max(USERDATA2.z,.01);if(u>=1.0)ACTIVE=false;VELOCITY.y-=grav*DELTA;VELOCITY*=exp(-drag*DELTA);float s=max(.0001,mix(USERDATA2.x,USERDATA2.y,pow(clamp(u,0.0,1.0),grow)));TRANSFORM[0]=vec4(s,0,0,0);TRANSFORM[1]=vec4(0,s,0,0);TRANSFORM[2]=vec4(0,0,s,0);CUSTOM=stretch?vec4(VELOCITY,u):vec4(USERDATA1.y+USERDATA1.w*USERDATA1.x,u,USERDATA1.z,USERDATA2.w);}

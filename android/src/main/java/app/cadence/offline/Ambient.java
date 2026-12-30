package app.cadence.offline;

import android.media.AudioTrack;
import java.util.Map;
import java.util.Random;

// One PCM writer for the entire scene. Slider changes replace a gain vector,
// never the track. No allocations or platform calls in the sample loop.
final class Ambient {
    private static final int RATE=24000;
    private static final String[] KEYS={"softRain","fire","ocean","forest","thunder","brownNoise","binaural","tickVolume"};
    private static final double[] QUIET=new double[KEYS.length];
    private volatile double[] target=QUIET;
    private Thread worker;

    private static double level(Map<String,Object> values,String key) {
        Object v=values.get(key);
        return v instanceof Number?Math.max(0,Math.min(1,((Number)v).doubleValue())):0;
    }
    synchronized void set(Map<String,Object> values){
        double[] g=new double[KEYS.length];
        double master=level(values,"master"),sum=0;
        for(int i=0;i<g.length;i++){
            g[i]=master*level(values,KEYS[i]);
            if(i==7&&!Boolean.TRUE.equals(values.get("mechanicalTick")))g[i]=0;
            sum+=g[i]*g[i];
        }
        double norm=1/Math.sqrt(Math.max(1,sum*.61));
        for(int i=0;i<g.length;i++)g[i]*=norm;
        target=sum>0?g:QUIET;
        if(worker==null && target!=QUIET){
            worker=new Thread(this::render,"CadenceAmbient");
            worker.start();
        }
    }
    void stop(){target=QUIET;}

    private void render(){
        AudioTrack out=null;
        try{
            android.os.Process.setThreadPriority(android.os.Process.THREAD_PRIORITY_AUDIO);
            Synth synth=new Synth();
            short[] block=new short[1024];
            out=Sounds.track();
            out.play();
            int quietFrames=0;
            while(true){
                double[] gains=target;
                synth.fill(block,gains);
                if(out.write(block,0,block.length)<0)break;
                quietFrames=gains==QUIET?quietFrames+1:0;
                if(quietFrames>=8){
                    synchronized(this){
                        if(target==QUIET){worker=null;break;}
                    }
                }
            }
            out.stop();
        }catch(RuntimeException e){
            android.util.Log.w("Cadence","Audio output unavailable",e);
        }finally{
            if(out!=null)out.release();
            synchronized(this){if(worker==Thread.currentThread())worker=null;}
        }
    }

    private static final class Synth {
        private static final double RAD=2*Math.PI/RATE;
        private static final double[] sine=new double[4096];
        static {for(int j=0;j<sine.length;j++)sine[j]=Math.sin(j*2*Math.PI/4096);}
        final double[] g=new double[KEYS.length];
        final Random random=new Random();
        int seed=random.nextInt()|1, crackWait=2200, birdWait=18000,stormWait=21500;
        int birdLeft, birdLen, repeats, stormAge=RATE*10;
        double air,wind,bass,low,deep,rumble,crack,snap,fireBass,phase,birdPitch,birdPan;
        double right, surf, beatWave, strength;
        long frame;
        double noise(){
            seed^=seed<<13;seed^=seed>>>17;seed^=seed<<5;
            return seed*(1.0/2147483648.0);
        }
        void fill(short[] pcm,double[] target){
            double t=frame/(double)RATE;
            double fade=target==QUIET?.0018:.00029;
            double tide=.5+.5*Math.sin(.92*t+.43*Math.sin(.38*t));
            double swell=.19+.81*tide*tide;
            double breeze=.52+.18*Math.sin(t*.77)+.29*Math.sin(t*.34+.9);
            double rain=.38+.06*Math.sin(t*.55);
            for(int i=0;i<pcm.length;i+=2,frame++){
                for(int j=0;j<g.length;j++)g[j]+=fade*(target[j]-g[j]);
                double a=noise(),b=noise(),f=noise();
                air+=.39*(a-air);right+=.39*(b-right);
                wind+=.038*(a-wind);
                low+=.013*(f-low);
                bass+=.004*(b-bass);
                deep+=.008*(bass-deep);
                fireBass+=.029*(b-fireBass);
                surf+=.09*(b-surf);
                // Irregular wood pops with two decay times.
                if(--crackWait<=0){
                    crackWait=160+random.nextInt(6100);
                    snap=.09+.42*Math.pow(random.nextDouble(),4);
                    crack=snap*.54;
                }
                snap*=.982;crack*=.997;
                double fire=.99*fireBass+.96*low+snap*f+crack*air;
                // Short, randomly spaced bird calls against moving foliage.
                if(--birdWait<=0){
                    phase=0;birdLen=birdLeft=2200+random.nextInt(3400);
                    if(repeats==0){
                        repeats=1+random.nextInt(3);
                        birdPitch=1720+random.nextDouble()*1470;
                        birdPan=random.nextDouble()-.5;
                    }
                    birdWait=birdLen+(--repeats>0?950+random.nextInt(3800):27000+random.nextInt(117000));
                }
                double song=0;
                if(birdLeft>0){
                    double x=1-birdLeft--/(double)birdLen;
                    phase+=RAD*(birdPitch+700*x+250*fragment(x*1.6));
                    song=.105*fragment(phase/(2*Math.PI))*4*x*(1-x);
                }
                // Distant thunder, with low filtered noise and staggered returns.
                if(--stormWait<=0){
                    stormAge=0;stormWait=RATE*(8+random.nextInt(12));
                    strength=.68+random.nextDouble()*.32;
                }
                int age=stormAge++;
                if(age==0||age==8500||age==21500||age==39700)rumble+=strength*(age==0?1:.41);
                rumble*=.999941;
                double thunder=rumble*(deep*6.4+low*.61)+bass*.72;
                int beat=(int)(frame%RATE);
                if(beat==0)beatWave=.26;
                beatWave*=.992;
                double tick=beat<1000?beatWave*fragment(beat*(1250.0/RATE)):0;
                double common=g[1]*fire+g[2]*(.95*low+swell*(.56*surf+1.6*bass))+
                    g[3]*(.48+breeze)*wind+g[4]*thunder+g[5]*bass*4.2+g[7]*tick;
                double hiss=g[2]*swell*.28+g[3]*breeze*.18;
                double l=common+air*(rain*g[0]+hiss)+g[3]*song*(1-birdPan)+g[6]*.12*fragment((frame%RATE)*175.0/RATE);
                double r=common+right*(rain*g[0]+hiss)+g[3]*song*(1+birdPan)+g[6]*.12*fragment((frame%RATE)*181.0/RATE);
                pcm[i]=Sounds.pcm(l/(1+.55*Math.abs(l)));
                pcm[i+1]=Sounds.pcm(r/(1+.55*Math.abs(r)));
            }
        }
        private static double fragment(double cycles){return sine[(int)(cycles*4096)&4095];}
    }
}

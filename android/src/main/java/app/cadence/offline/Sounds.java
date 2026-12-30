package app.cadence.offline;

import android.media.*;
import java.util.Map;


final class Sounds {
    private final Ambient ambient=new Ambient();
    private static final int RATE=24000;
    private static final double step=2*Math.PI/RATE;
    static AudioTrack track(){
        return new AudioTrack.Builder().setAudioAttributes(new AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA).setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build())
            .setAudioFormat(new AudioFormat.Builder().setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                .setSampleRate(RATE).setChannelMask(AudioFormat.CHANNEL_OUT_STEREO).build())
            .setBufferSizeInBytes(Math.max(8192,AudioTrack.getMinBufferSize(RATE,AudioFormat.CHANNEL_OUT_STEREO,AudioFormat.ENCODING_PCM_16BIT))).build();
    }
    void stop(){ambient.stop();}
    void mix(Map<String,Object> mix){ambient.set(mix);}
    static short pcm(double v){return (short)(Math.max(-1,Math.min(1,v))*28000);}
    void chime(String tone,double volume){
        new Thread(()->{
            AudioTrack out=track();
            try{
                double f=tone.equals("bell")?720:tone.equals("marimba")?466:988;
                short[] buf=new short[4*RATE];
                for(int i=0;i<2*RATE;i++){
                    double t=i/(double)RATE;
                    double amp=volume*.45*Math.min(1,t*150)*Math.exp(-t*(f==466?7:3));
                    buf[2*i]=buf[2*i+1]=pcm(amp*(Math.sin(step*i*f)+.23*Math.sin(step*i*f*2.02)));
                }
                out.play();out.write(buf,0,buf.length);out.stop();
            }finally{out.release();}
        },"CadenceChime").start();
    }
}

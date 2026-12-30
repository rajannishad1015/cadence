package app.cadence.offline;

import android.app.*;
import android.content.*;
import android.media.*;
import android.os.*;
import org.json.*;
import java.util.*;

// The same persisted clock drives the widget, foreground player and Flutter.
public final class Playback extends Service {
    private static final String CHANNEL="cadence_background";
    private static Playback active;
    private static boolean pending;
    private static final int FLAGS=PendingIntent.FLAG_IMMUTABLE|PendingIntent.FLAG_UPDATE_CURRENT;
    private final Handler main=new Handler(Looper.getMainLooper());
    private final Ambient engine=new Ambient();
    private AudioManager manager;
    private AudioFocusRequest request;
    private boolean hasFocus,waiting;
    private final BroadcastReceiver noisy=new BroadcastReceiver(){
        @Override public void onReceive(Context c,Intent i){silence();}
    };
    private final Runnable finish=()->{
        try{
            JSONObject data=ClockHub.read(this);
            long end=data.optLong("sleepEnd");
            if(end>0&&end<=System.currentTimeMillis())silence();
            else apply(data);
        }catch(Exception ex){halt();}
    };
    private static boolean shouldPlay(JSONObject state){
        JSONObject mix=state.optJSONObject("bgMix"),timer=state.optJSONObject("timer");
        if(mix==null||mix.optDouble("master",0)<=0||timer==null)return false;
        long end=state.optLong("sleepEnd");
        if(end>0){
            if(end<=System.currentTimeMillis())return false;
        }else if(!FocusGuard.working(timer)||
                timer.optString("started","").equals(state.optString("mutedSession","")))return false;
        for(Iterator<String> it=mix.keys();it.hasNext();){
            String key=it.next();
            if("master".equals(key)||"tickVolume".equals(key)&&!mix.optBoolean("mechanicalTick"))continue;
            if(mix.optDouble(key,0)>0)return true;
        }
        return false;
    }
    static void sync(Context c,JSONObject state,boolean allowStart){
        if(active!=null){active.apply(state);return;}
        if(!allowStart || pending || !shouldPlay(state))return;
        try{
            pending=true;
            c.startForegroundService(new Intent(c,Playback.class));
        }catch(RuntimeException e){
            pending=false;
            MainActivity.playbackError();
        }
    }
    static void adjust(Map<String,Object> levels){
        if(active!=null&&active.hasFocus)active.engine.set(levels);
    }
    private void focusChanged(int change){
        if(active!=this)return;
        if(change==AudioManager.AUDIOFOCUS_GAIN){
            waiting=false;hasFocus=true;finish.run();
        }else if(change==AudioManager.AUDIOFOCUS_LOSS)silence();
        else{hasFocus=false;waiting=true;engine.stop();}
    }
    @Override public void onCreate(){
        super.onCreate();
        manager=getSystemService(AudioManager.class);
        request=new AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
            .setAudioAttributes(new AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA)
                .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build())
            .setOnAudioFocusChangeListener(this::focusChanged,main).build();
        IntentFilter filter=new IntentFilter(AudioManager.ACTION_AUDIO_BECOMING_NOISY);
        if(Build.VERSION.SDK_INT>=33)registerReceiver(noisy,filter,RECEIVER_NOT_EXPORTED);
        else registerReceiver(noisy,filter);
    }
    private Notification notice(){
        NotificationChannel channel=new NotificationChannel(CHANNEL,"Background sounds",NotificationManager.IMPORTANCE_LOW);
        channel.setSound(null,null);channel.setShowBadge(false);
        getSystemService(NotificationManager.class).createNotificationChannel(channel);
        PendingIntent open=PendingIntent.getActivity(this,70,new Intent(this,MainActivity.class)
            .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP|Intent.FLAG_ACTIVITY_CLEAR_TOP),FLAGS);
        PendingIntent stop=PendingIntent.getBroadcast(this,71,new Intent(this,TimerAlarm.class)
            .setAction(ClockHub.ACTION+"silence"),FLAGS);
        return new Notification.Builder(this,CHANNEL).setSmallIcon(R.drawable.ic_alert)
            .setContentTitle("Cadence · Ambient sound").setContentText("Stopping sound keeps your timer running")
            .setContentIntent(open).setOngoing(true).setOnlyAlertOnce(true)
            .addAction(new Notification.Action.Builder(android.graphics.drawable.Icon.createWithResource(this,android.R.drawable.ic_media_pause),"Stop sound",stop).build())
            .build();
    }
    @Override public int onStartCommand(Intent intent,int flags,int id){
        pending=false;active=this;
        try{
            startForeground(12,notice());
            apply(ClockHub.read(this));
        }catch(Exception ex){halt();MainActivity.playbackError();}
        return START_NOT_STICKY;
    }
    private void apply(JSONObject data){
        main.removeCallbacks(finish);
        if(!shouldPlay(data)){halt();return;}
        long end=data.optLong("sleepEnd");
        if(end<=0)end=data.optJSONObject("timer").optLong("deadline");
        if(end>0)main.postDelayed(finish,Math.max(1,end-System.currentTimeMillis()));
        if(waiting)return;
        if(!hasFocus){
            hasFocus=manager.requestAudioFocus(request)==AudioManager.AUDIOFOCUS_REQUEST_GRANTED;
            if(!hasFocus){halt();MainActivity.playbackError();return;}
        }
        Map<String,Object> levels=new HashMap<>();
        JSONObject mix=data.optJSONObject("bgMix");
        for(Iterator<String> it=mix.keys();it.hasNext();){
            String key=it.next();levels.put(key,mix.opt(key));
        }
        engine.set(levels);
    }
    private void silence(){
        if(active!=this)return;
        try{MainActivity.receiveClock(ClockHub.command(this,"silence",0));}
        catch(JSONException e){halt();}
    }
    private void halt(){
        if(active==this)active=null;
        main.removeCallbacks(finish);
        engine.stop();
        if(hasFocus||waiting)manager.abandonAudioFocusRequest(request);
        hasFocus=waiting=false;
        stopForeground(STOP_FOREGROUND_REMOVE);
        stopSelf();
    }
    @Override public void onDestroy(){
        if(active==this)active=null;
        main.removeCallbacks(finish);
        unregisterReceiver(noisy);
        engine.stop();manager.abandonAudioFocusRequest(request);
        super.onDestroy();
    }
    @Override public IBinder onBind(Intent i){return null;}
}

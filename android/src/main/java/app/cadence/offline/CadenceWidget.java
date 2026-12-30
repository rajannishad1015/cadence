package app.cadence.offline;

import android.app.*;
import android.appwidget.*;
import android.content.*;
import android.os.*;
import android.view.View;
import android.widget.RemoteViews;
import org.json.JSONObject;
import java.util.Locale;

public final class CadenceWidget extends AppWidgetProvider {
    private static final int FLAGS=PendingIntent.FLAG_IMMUTABLE|PendingIntent.FLAG_UPDATE_CURRENT;
    private static final String LIVE="cadence_live";
    private static PendingIntent action(Context c,String name){
        return PendingIntent.getBroadcast(c,20,new Intent(c,TimerAlarm.class)
            .setAction(ClockHub.ACTION+name),FLAGS);
    }
    private static PendingIntent open(Context c){
        return PendingIntent.getActivity(c,21,new Intent(c,MainActivity.class)
            .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP|Intent.FLAG_ACTIVITY_CLEAR_TOP),FLAGS);
    }
    @Override public void onReceive(Context context, Intent intent) {
        String action = intent.getAction();
        if (Intent.ACTION_TIME_CHANGED.equals(action) || Intent.ACTION_TIMEZONE_CHANGED.equals(action)) {
            AppWidgetManager manager = AppWidgetManager.getInstance(context);
            if (manager != null) onUpdate(context, manager,
                manager.getAppWidgetIds(new ComponentName(context, CadenceWidget.class)));
            return;
        }
        super.onReceive(context, intent);
    }
    @Override public void onUpdate(Context c,AppWidgetManager manager,int[] ids){
        try { draw(c,manager,ids,ClockHub.read(c)); }
        catch(Exception e){android.util.Log.w("Cadence","Widget update failed",e);}
    }
    private static void draw(Context c,AppWidgetManager manager,int[] ids,JSONObject state){
        if(ids.length==0)return;
        RemoteViews v=views(c,state,false);
        int hour=java.time.LocalTime.now().getHour();
        boolean auto=state.optBoolean("dynamicTheme",true);
        boolean night=auto ? hour<6 || hour>=19 : state.optBoolean("dark");
        int surface=night ? R.drawable.glass_night : R.drawable.glass_day;
        if (auto && !night) {
            surface=hour<12 ? R.drawable.glass_morning :
                hour<17 ? R.drawable.glass_afternoon : R.drawable.glass_sunset;
        }
        v.setInt(R.id.surface,"setBackgroundResource",surface);
        int ink=night?0xfffff3df:0xff113a32;
        for(int id:new int[]{R.id.counter,R.id.still,R.id.mode,R.id.garden,R.id.reset})
            v.setTextColor(id,ink);
        int plants=state.optInt("plants");
        v.setTextViewText(R.id.garden,plants+(plants==1?" plant":" plants"));
        manager.updateAppWidget(ids,v);
    }
    private static RemoteViews views(Context c,JSONObject state,boolean compact){
        JSONObject timer=state.optJSONObject("timer");
        boolean ready=timer!=null;
        if(!ready)timer=new JSONObject();
        boolean running=ClockHub.running(timer),flow=ClockHub.flow(timer);
        long now=System.currentTimeMillis(),base=SystemClock.elapsedRealtime();
        int seconds=ClockHub.seconds(timer,now);
        RemoteViews v=new RemoteViews(c.getPackageName(),compact?R.layout.live:R.layout.widget);
        v.setTextViewText(R.id.mode,ready?ClockHub.label(timer):"Open Cadence");
        v.setViewVisibility(R.id.counter,running?View.VISIBLE:View.GONE);
        v.setViewVisibility(R.id.still,running?View.GONE:View.VISIBLE);
        if(running){
            long offset=flow?timer.optLong("flowStart")-now-timer.optInt("flowBase")*1000L
                :timer.optLong("deadline")-now;
            v.setChronometerCountDown(R.id.counter,!flow);
            v.setChronometer(R.id.counter,base+offset,null,true);
        }else{
            v.setChronometer(R.id.counter,base,null,false);
            v.setTextViewText(R.id.still,String.format(Locale.ROOT,"%02d:%02d",seconds/60,seconds%60));
        }
        v.setTextViewText(R.id.play,!ready?"Open":running?"Pause":timer.isNull("started")?"Start":"Resume");
        v.setOnClickPendingIntent(R.id.play,ready?action(c,running?"pause":"play"):open(c));
        v.setOnClickPendingIntent(R.id.surface,open(c));
        if(!compact)v.setOnClickPendingIntent(R.id.reset,ready?action(c,"reset"):open(c));
        return v;
    }
    static void render(Context c,JSONObject state){
        AppWidgetManager widgets=AppWidgetManager.getInstance(c);
        if(widgets!=null){
            int[] ids=widgets.getAppWidgetIds(new ComponentName(c,CadenceWidget.class));
            draw(c,widgets,ids,state);
        }
        NotificationManager manager=c.getSystemService(NotificationManager.class);
        JSONObject timer=state.optJSONObject("timer");
        if(timer==null||timer.isNull("started")||!state.optBoolean("desktopNotifications")||!manager.areNotificationsEnabled()){
            manager.cancel(11);
            return;
        }
        NotificationChannel channel=new NotificationChannel(LIVE,"Live timer",NotificationManager.IMPORTANCE_LOW);
        channel.setSound(null,null);channel.setShowBadge(false);
        manager.createNotificationChannel(channel);
        boolean active=ClockHub.running(timer);
        Notification.Builder b=new Notification.Builder(c,LIVE)
            .setSmallIcon(R.drawable.ic_alert).setColor(0xffd44c13)
            .setContentTitle(ClockHub.label(timer)).setContentText(active?"Timer running":"Paused")
            .setCategory(Notification.CATEGORY_STOPWATCH).setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(open(c)).setOngoing(true).setOnlyAlertOnce(true).setShowWhen(false)
            .setStyle(new Notification.DecoratedCustomViewStyle())
            .setCustomContentView(views(c,state,true))
            .setCustomBigContentView(views(c,state,true))
            .addAction(new Notification.Action.Builder(android.graphics.drawable.Icon.createWithResource(c,R.drawable.ic_alert),
                "Reset",action(c,"reset")).build());
        try{manager.notify(11,b.build());}catch(SecurityException ignored){}
    }
}

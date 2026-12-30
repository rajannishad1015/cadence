package app.cadence.offline;

import android.accessibilityservice.*;
import android.app.*;
import android.content.*;
import android.content.pm.*;
import android.os.SystemClock;
import android.telecom.TelecomManager;
import android.view.accessibility.AccessibilityEvent;
import android.widget.Toast;
import org.json.JSONObject;
import java.util.*;

public final class FocusGuard extends AccessibilityService {
    private static FocusGuard connected;
    private static final String PREF="focus_guard";
    private Set<String> targets=Collections.emptySet();
    private long last;
    private static SharedPreferences prefs(Context c){
        return c.getSharedPreferences(PREF,MODE_PRIVATE);
    }
    static boolean available(){return connected!=null;}
    static List<String> chosen(Context c){
        return new ArrayList<>(prefs(c).getStringSet("apps",Collections.emptySet()));
    }
    static boolean enabled(Context c){return prefs(c).getBoolean("enabled",false);}
    static void configure(Context c,List<String> apps,boolean enable){
        Set<String> selected=new HashSet<>(apps);
        selected.removeAll(protectedApps(c));
        prefs(c).edit().putStringSet("apps",selected)
            .putBoolean("enabled",enable&&!selected.isEmpty()).apply();
        if(connected!=null)connected.update();
    }

    private static Set<String> protectedApps(Context c){
        Set<String> safe=new HashSet<>(Arrays.asList(c.getPackageName(),"com.android.settings",
            "com.android.systemui","com.android.phone","com.android.permissioncontroller",
            "com.google.android.permissioncontroller","com.android.emergency"));
        TelecomManager calls=c.getSystemService(TelecomManager.class);
        if(calls!=null)safe.add(calls.getDefaultDialerPackage());
        PackageManager pm=c.getPackageManager();
        for(Intent intent:new Intent[]{
            new Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME),
            new Intent(android.provider.Settings.ACTION_SETTINGS),
            new Intent(Intent.ACTION_DIAL)}){
            for(ResolveInfo info:pm.queryIntentActivities(intent,0))safe.add(info.activityInfo.packageName);
        }
        return safe;
    }

    static Map<String,String> choices(Context c){
        Map<String,String> result=new HashMap<>();
        Set<String> safe=protectedApps(c);
        PackageManager pm=c.getPackageManager();
        for(ResolveInfo app:pm.queryIntentActivities(
                new Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER),0)){
            String id=app.activityInfo.packageName;
            if(!safe.contains(id))result.put(id,app.loadLabel(pm).toString());
        }
        return result;
    }
    static boolean working(JSONObject timer){
        if(timer==null)return false;
        return ClockHub.flow(timer)?timer.optLong("flowStart")>0:
            "focus".equals(timer.optString("mode")) && timer.optLong("deadline")>System.currentTimeMillis();
    }
    static void refresh(){if(connected!=null)connected.update();}
    private void update(){
        Set<String> selected=new HashSet<>();
        try{
            if(enabled(this)&&working(ClockHub.read(this).optJSONObject("timer"))){
                selected.addAll(chosen(this));
                selected.removeAll(protectedApps(this));
            }
        }catch(Exception ignored){selected.clear();}
        if(targets.equals(selected))return;
        targets=selected;
        AccessibilityServiceInfo info=getServiceInfo();
        if(info!=null){
            info.eventTypes=selected.isEmpty()?0:AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED;
            info.packageNames=selected.isEmpty()?new String[]{getPackageName()}:selected.toArray(new String[0]);
            setServiceInfo(info);
        }
    }
    @Override protected void onServiceConnected(){connected=this;update();}
    @Override public void onAccessibilityEvent(AccessibilityEvent event){
        if(event.getEventType()!=AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED ||
            event.getPackageName()==null || !targets.contains(event.getPackageName().toString()))return;
        try{
            if(!enabled(this)||!working(ClockHub.read(this).optJSONObject("timer"))){update();return;}
            long now=SystemClock.elapsedRealtime();
            if(now-last<450)return;
            last=now;
            if(performGlobalAction(GLOBAL_ACTION_HOME))
                Toast.makeText(this,"Cadence · Strict Focus is on",Toast.LENGTH_SHORT).show();
        }catch(Exception ignored){ }
    }
    @Override public void onInterrupt(){}
    @Override public boolean onUnbind(Intent intent){
        if(connected==this)connected=null;
        targets=Collections.emptySet();
        return super.onUnbind(intent);
    }
    @Override public void onDestroy(){if(connected==this)connected=null;super.onDestroy();}
}

package app.cadence.offline;

import android.Manifest;
import android.app.*;
import android.content.Intent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.IntentFilter;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.*;
import android.webkit.*;
import java.io.*;
import java.nio.charset.StandardCharsets;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public final class MainActivity extends FlutterActivity {
    private MethodChannel.Result picker, permission;
    private MethodChannel device;
    private static MethodChannel active;
    static void receiveClock(String json) {
        if(active!=null && json!=null) active.invokeMethod("clockChanged",json);
    }
    static void playbackError(){if(active!=null)active.invokeMethod("playbackUnavailable",null);}
    private final BroadcastReceiver localTime = new BroadcastReceiver() {
        @Override public void onReceive(Context context, Intent intent) {
            if (device != null) device.invokeMethod("localTimeChanged", null);
            if(device!=null && PowerManager.ACTION_POWER_SAVE_MODE_CHANGED.equals(intent.getAction()))
                device.invokeMethod("batterySaver",getSystemService(PowerManager.class).isPowerSaveMode());
        }
    };
    private String outgoing;
    private final Sounds sounds = new Sounds();
    private final Handler ui = new Handler(Looper.getMainLooper());

    @Override protected void onCreate(Bundle state) {
        super.onCreate(state);
        IntentFilter clock = new IntentFilter(Intent.ACTION_TIME_CHANGED);
        clock.addAction(Intent.ACTION_TIMEZONE_CHANGED);
        clock.addAction(Intent.ACTION_DATE_CHANGED);
        clock.addAction(PowerManager.ACTION_POWER_SAVE_MODE_CHANGED);
        if (Build.VERSION.SDK_INT >= 33) registerReceiver(localTime, clock, RECEIVER_NOT_EXPORTED);
        else registerReceiver(localTime, clock);
        if (Build.VERSION.SDK_INT >= 31) {
            getSplashScreen().setOnExitAnimationListener(v -> {
                if (!android.animation.ValueAnimator.areAnimatorsEnabled()) {
                    v.remove();
                    return;
                }
                android.view.View icon = v.getIconView();
                android.view.animation.Interpolator ease = new android.view.animation.PathInterpolator(.22f, .8f, .32f, 1f);
                if (icon != null) {
                    icon.animate().scaleX(.88f).scaleY(.88f).alpha(0f)
                        .setInterpolator(ease).setDuration(260).start();
                }
                v.animate().alpha(0f).setDuration(330).setInterpolator(ease)
                    .withEndAction(v::remove).start();
            });
        }
    }

    @Override public void configureFlutterEngine(FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        device = new MethodChannel(engine.getDartExecutor().getBinaryMessenger(), "cadence/device");
        active=device;
        device.setMethodCallHandler((call, reply) -> {
            try {
                switch (call.method) {
                    case "power":reply.success(getSystemService(PowerManager.class).isPowerSaveMode());return;
                    case "guardState":{
                        java.util.Map<String,Object> status=new java.util.HashMap<>();
                        status.put("access",FocusGuard.available());
                        status.put("enabled",FocusGuard.enabled(this));
                        status.put("apps",FocusGuard.chosen(this));
                        reply.success(status);return;
                    }
                    case "guardSave":
                        FocusGuard.configure(this,call.argument("apps"),Boolean.TRUE.equals(call.argument("enabled")));break;
                    case "guardSettings":
                        startActivity(new Intent(android.provider.Settings.ACTION_ACCESSIBILITY_SETTINGS));break;
                    case "guardApps":
                        new Thread(()->{
                            try{
                                java.util.Map<String,String> apps=FocusGuard.choices(this);
                                ui.post(()->reply.success(apps));
                            }catch(Exception e){ui.post(()->reply.error("apps","App list unavailable",null));}
                        },"CadenceApps").start();return;
                    case "bgLevels":Playback.adjust(call.arguments());break;
                    case "path": reply.success(getFilesDir().getAbsolutePath()); return;
                    case "legacy": readLegacy(reply); return;
                    case "clockRead": reply.success(ClockHub.read(this).toString());return;
                    case "clockSave": reply.success(ClockHub.sync(this,(String)call.arguments));return;
                    case "clockAck": ClockHub.saved(this,((Number)call.arguments).longValue());break;
                    case "clockExpire":
                        reply.success(ClockHub.command(this,"alarm",((Number)call.arguments).longValue()));return;
                    case "pinWidget":
                        android.appwidget.AppWidgetManager widgets=android.appwidget.AppWidgetManager.getInstance(this);
                        reply.success(widgets!=null && widgets.isRequestPinAppWidgetSupported() &&
                            widgets.requestPinAppWidget(new android.content.ComponentName(this,CadenceWidget.class),null,null));
                        return;
                    case "finish":
                        TimerAlarm.finish(this, call.argument("focus"), ((Number)call.argument("end")).longValue()); break;
                    case "permission":
                        if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS)!=PackageManager.PERMISSION_GRANTED) {
                            if (permission!=null) {reply.success(false);return;}
                            permission=reply;
                            requestPermissions(new String[]{Manifest.permission.POST_NOTIFICATIONS},42);
                        } else reply.success(getSystemService(NotificationManager.class).areNotificationsEnabled());
                        return;
                    case "export": case "import":
                        if (picker != null) {reply.error("busy","Document picker is busy",null);return;}
                        boolean save=call.method.equals("export");
                        outgoing=call.argument("data");
                        String name=call.argument("name");
                        Intent doc=new Intent(save?Intent.ACTION_CREATE_DOCUMENT:Intent.ACTION_OPEN_DOCUMENT)
                            .addCategory(Intent.CATEGORY_OPENABLE).putExtra(Intent.EXTRA_LOCAL_ONLY,true)
                            .setType(save?(name.endsWith(".json")?"application/json":name.endsWith(".csv")?"text/csv":"text/markdown"):"*/*");
                        if(save) doc.putExtra(Intent.EXTRA_TITLE,name);
                        startActivityForResult(doc,save?40:41); picker=reply; return;
                    case "sound": sounds.mix(call.arguments()); break;
                    case "chime": sounds.chime(call.argument("tone"), ((Number)call.argument("volume")).doubleValue()); break;
                    default: reply.notImplemented();return;
                }
                reply.success(null);
            } catch(Exception ex){ reply.error("native",ex.toString(),null); }
        });
    }

    // One-time, read-only migration from v3. No UI or remote page is loaded here.
    private void readLegacy(MethodChannel.Result reply) {
        if (!new File(getDataDir(),"app_webview").exists()) {reply.success(null);return;}
        WebView old=new WebView(this);
        WebSettings settings=old.getSettings();
        settings.setJavaScriptEnabled(true);
        settings.setDomStorageEnabled(true);
        settings.setBlockNetworkLoads(true);
        settings.setAllowFileAccess(false);
        settings.setAllowContentAccess(false);
        class Reader extends WebViewClient implements Runnable {
            boolean done;
            @Override public void onPageFinished(WebView view,String url) {
                if(done) return;
                view.evaluateJavascript("[localStorage.getItem('cadence_pomodoro_state_v2'),localStorage.getItem('cadence_timer_v1')]",value->{
                    if(done)return;
                    done=true;ui.removeCallbacks(this);reply.success(value);ui.post(old::destroy);
                });
            }
            @Override public void run(){
                if(!done){done=true;old.destroy();reply.error("legacy","Previous data could not be read",null);}
            }
        }
        Reader reader=new Reader();
        old.setWebViewClient(reader);
        ui.postDelayed(reader,4000);
        old.loadDataWithBaseURL("https://cadence.invalid/","<!doctype html><title>Migration</title>","text/html","UTF-8",null);
    }

    @Override public void onRequestPermissionsResult(int code,String[] names,int[] results) {
        super.onRequestPermissionsResult(code,names,results);
        if(code==42 && permission!=null){
            permission.success(getSystemService(NotificationManager.class).areNotificationsEnabled());
            permission=null;
        }
    }

    @Override protected void onActivityResult(int code,int result,Intent data) {
        super.onActivityResult(code,result,data);
        if(picker==null || (code!=40 && code!=41)) return;
        MethodChannel.Result reply=picker;picker=null;
        String text=outgoing;outgoing=null;
        Uri uri=result==RESULT_OK && data!=null?data.getData():null;
        if(uri==null || !"content".equals(uri.getScheme())) {reply.success(null);return;}
        new Thread(()->{
            try {
                if(code==40){
                    try(OutputStream out=getContentResolver().openOutputStream(uri,"wt")){
                        out.write(text.getBytes(StandardCharsets.UTF_8));
                    }
                    ui.post(()->reply.success("saved"));
                } else {
                    try(InputStream in=getContentResolver().openInputStream(uri);ByteArrayOutputStream bytes=new ByteArrayOutputStream()){
                        byte[] b=new byte[8192];int n;
                        while((n=in.read(b))!=-1){
                            if(bytes.size()+n>32000000)throw new IOException("Backup exceeds 32 MB");
                            bytes.write(b,0,n);
                        }
                        String json=bytes.toString("UTF-8");ui.post(()->reply.success(json));
                    }
                }
            }catch(Exception e){ui.post(()->reply.error("document",e.toString(),null));}
        },"CadenceDocument").start();
    }
    @Override protected void onDestroy(){ unregisterReceiver(localTime); if(active==device)active=null; sounds.stop();super.onDestroy(); }
}

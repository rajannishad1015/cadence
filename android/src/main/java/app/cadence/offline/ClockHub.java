package app.cadence.offline;

import android.content.*;
import android.os.Build;
import android.app.*;
import org.json.*;
import java.time.Instant;
import java.time.ZoneId;
import java.util.Locale;

// Main-looper only. The remote controls share one small durable clock.
// Keep finished sessions until Flutter has atomically saved them to disk.
final class ClockHub {
    static final String ACTION = "app.cadence.offline.CLOCK.";
    private static SharedPreferences prefs(Context c) {
        return c.getSharedPreferences("cadence_clock", Context.MODE_PRIVATE);
    }
    static JSONObject read(Context c) throws JSONException {
        return new JSONObject(prefs(c).getString("state", "{}"));
    }
    private static void write(Context c, JSONObject state) {
        prefs(c).edit().putString("state", state.toString()).apply();
    }
    static void saved(Context c, long rev) throws JSONException {
        JSONObject state=read(c);
        if (state.optLong("rev")==rev && state.has("pending")) {
            state.remove("pending");
            write(c,state);
        }
    }
    static String sync(Context c, String raw) throws JSONException {
        JSONObject old=read(c), incoming=new JSONObject(raw);
        if (incoming.optLong("rev") < old.optLong("rev")) return old.toString();
        if (old.has("pending")) incoming.put("pending", old.getJSONArray("pending"));
        write(c,incoming);
        refresh(c,incoming);
        Playback.sync(c,incoming,true);
        return null;
    }
    static boolean flow(JSONObject timer) {return "flow".equals(timer.optString("mode"));}
    static boolean running(JSONObject timer) {
        return timer.optLong("deadline")>0 || timer.optLong("flowStart")>0;
    }
    static int seconds(JSONObject timer,long now) {
        if(flow(timer)){
            long from=timer.optLong("flowStart");
            return timer.optInt("flowBase")+(from>0?(int)Math.max(0,(now-from)/1000):0);
        }
        long end=timer.optLong("deadline");
        return end>0?(int)Math.max(0,(end-now+999)/1000):timer.optInt("remaining",1500);
    }
    static String label(JSONObject timer){
        switch(timer.optString("mode","focus")){
            case "flow":return "Flowmodoro";
            case "shortBreak":return "Short break";
            case "longBreak":return "Long break";
            default:return "Focus";
        }
    }
    private static void start(JSONObject timer,long now) throws JSONException {
        if(timer.isNull("started")) timer.put("started",Instant.ofEpochMilli(now).toString());
        if(flow(timer)) timer.put("flowStart",now);
        else timer.put("deadline",now+timer.getLong("remaining")*1000L);
    }
    private static void reset(JSONObject state,JSONObject t,String mode) throws JSONException{
        t.put("mode",mode).put("flowBase",0).put("remaining",mode.equals("flow")?0:state.getInt(mode+"Minutes")*60);
        t.remove("started"); t.remove("deadline"); t.remove("flowStart");
    }
    private static void complete(Context c,JSONObject state,JSONObject t,long end,long now) throws JSONException{
        boolean focus="focus".equals(t.getString("mode"));
        if(focus){
            Instant finish=Instant.ofEpochMilli(end);
            JSONObject session=new JSONObject()
                .put("id","clock-"+end).put("source","timer").put("mode","focus")
                .put("status","completed").put("taskId",state.opt("taskId"))
                .put("taskTitle",state.optString("title","Deep Focus Block"))
                .put("projectId",state.optString("projectId","general"))
                .put("durationMinutes",state.getInt("focusMinutes"))
                .put("plannedMinutes",state.getInt("focusMinutes"))
                .put("startedAt",t.optString("started",finish.toString()))
                .put("endedAt",finish.toString())
                .put("dateKey",finish.atZone(ZoneId.systemDefault()).toLocalDate().toString());
            JSONArray pending=state.optJSONArray("pending");
            if(pending==null)pending=new JSONArray();
            state.put("pending",pending.put(session));
            state.put("plants",state.optInt("plants")+1);
            int cycles=t.optInt("cycles")+1;
            boolean longer=cycles>=state.optInt("longBreakInterval",4);
            t.put("cycles",longer?0:cycles);
            reset(state,t,longer?"longBreak":"shortBreak");
        }else reset(state,t,"focus");
        state.put("finished",end);
        if(state.optBoolean(focus?"autoStartBreaks":"autoStartFocus")) start(t,now);
        if(state.optBoolean("desktopNotifications")) TimerAlarm.finish(c,focus,end);
    }
    // A late alarm or tap for a previous interval must not alter its replacement.
    static String command(Context c,String command,long expected) throws JSONException{
        JSONObject state=read(c), t=state.optJSONObject("timer");
        if(t==null)return null;
        long now=System.currentTimeMillis(), end=t.optLong("deadline");
        if("alarm".equals(command) && expected!=end)return state.toString();
        if("silence".equals(command)){
            state.remove("sleepEnd");
            state.put("mutedSession",t.isNull("started")?JSONObject.NULL:t.opt("started"));
            if(end>0 && end<=now)complete(c,state,t,end,now);
        }else if(end>0 && end<=now){
            complete(c,state,t,end,now);
        }else if("pause".equals(command)&&running(t)){
            t.put(flow(t)?"flowBase":"remaining",seconds(t,now));
            t.remove("deadline");t.remove("flowStart");
        }else if("play".equals(command)&&!running(t)){
            start(t,now);
        }else if("reset".equals(command)){
            reset(state,t,t.getString("mode"));
        }else{
            refresh(c,state);
            return state.toString();
        }
        state.put("rev",state.optLong("rev")+1);
        write(c,state);
        refresh(c,state);
        Playback.sync(c,state,!"restore".equals(command));
        return state.toString();
    }
    static void refresh(Context c,JSONObject state) {
        JSONObject t=state.optJSONObject("timer");
        if(t==null)return;
        TimerAlarm.schedule(c,t.optLong("deadline"),"focus".equals(t.optString("mode")));
        CadenceWidget.render(c,state);
        FocusGuard.refresh();
    }
}

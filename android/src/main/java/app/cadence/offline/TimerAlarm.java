package app.cadence.offline;

import android.app.*;
import android.content.*;
import android.os.Build;

public final class TimerAlarm extends BroadcastReceiver {
    private static final String CHANNEL = "cadence_intervals";
    private static final int FLAGS = PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT;

    private static SharedPreferences alarms(Context c) {
        return c.getSharedPreferences("timer", Context.MODE_PRIVATE);
    }

    static void schedule(Context c, long end, boolean focus) {
        AlarmManager manager = c.getSystemService(AlarmManager.class);
        Intent alarm = new Intent(c, TimerAlarm.class).putExtra("end", end).putExtra("focus", focus);
        PendingIntent intent = PendingIntent.getBroadcast(c, 1, alarm, FLAGS);
        manager.cancel(intent);
        alarms(c).edit().putLong("end", end).apply();
        if (end <= System.currentTimeMillis()) return;
        if (Build.VERSION.SDK_INT < 31 || manager.canScheduleExactAlarms()) {
            try {
                manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, end, intent);
                return;
            } catch (SecurityException ignored) { /* Permission changed. */ }
        }
        manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, end, intent);
    }

    @Override public void onReceive(Context c, Intent intent) {
        long end = intent.getLongExtra("end", 0);
        String action=intent.getAction();
        try {
            if(action!=null && action.startsWith(ClockHub.ACTION)){
                MainActivity.receiveClock(ClockHub.command(c,action.substring(ClockHub.ACTION.length()),0));
            } else if(Intent.ACTION_BOOT_COMPLETED.equals(action) || Intent.ACTION_MY_PACKAGE_REPLACED.equals(action)){
                MainActivity.receiveClock(ClockHub.command(c,"restore",0));
            } else if (end != 0 && end == alarms(c).getLong("end", 0)){
                if(ClockHub.read(c).has("timer")) MainActivity.receiveClock(ClockHub.command(c,"alarm",end));
                else finish(c, intent.getBooleanExtra("focus", true), end);
            }
        }catch(org.json.JSONException e){android.util.Log.w("Cadence","Invalid clock",e);}
    }

    static void finish(Context c, boolean focus, long end) {
        NotificationManager manager = c.getSystemService(NotificationManager.class);
        if (!manager.areNotificationsEnabled()) return;
        if (end != 0 && end == alarms(c).getLong("last", 0)) return;
        alarms(c).edit().putLong("last", end).apply();
        manager.createNotificationChannel(new NotificationChannel(
            CHANNEL, "Focus and break timers", NotificationManager.IMPORTANCE_HIGH));
        PendingIntent open = PendingIntent.getActivity(c, 2, new Intent(c, MainActivity.class), FLAGS);
        Notification notification = new Notification.Builder(c, CHANNEL)
            .setSmallIcon(R.drawable.ic_alert).setColor(0xffd44c13)
            .setContentTitle(focus ? "Focus block complete" : "Break complete")
            .setContentText(focus ? "Time for a recovery break." : "Ready for your next focus block?")
            .setCategory(Notification.CATEGORY_ALARM).setAutoCancel(true).setContentIntent(open).build();
        try { manager.notify(10, notification); } catch (SecurityException ignored) { }
    }
}

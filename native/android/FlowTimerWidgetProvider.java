package com.flowpomodoro.app;

import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.os.SystemClock;
import android.view.View;
import android.widget.RemoteViews;

/** Minuteur et série (4 x 2), styled like the app's current theme. A tap on the button starts or stops the timer. */
public class FlowTimerWidgetProvider extends AppWidgetProvider {
    @Override
    public void onUpdate(Context context, AppWidgetManager manager, int[] ids) {
        RemoteViews views = render(context, true);
        for (int id : ids) manager.updateAppWidget(id, views);
    }

    /** Shared with FlowPomodoroWidgetProvider: {@code timer} picks what the big line shows. */
    static RemoteViews render(Context context, boolean timer) {
        SharedPreferences p = context.getSharedPreferences(FlowPomodoroWidgetProvider.PREFS, Context.MODE_PRIVATE);
        String cat = p.getString("activeCategory", "Focus");
        boolean running = p.getBoolean("isRunning", false);
        boolean isBreak = p.getBoolean("isBreak", false);
        long endsAt = p.getLong("endsAt", 0);
        int remaining = p.getInt("remainingSeconds", p.getInt("plannedMinutes", 25) * 60);
        int streak = p.getInt("streak", 0);
        String theme = isBreak ? "break" : p.getString("theme", "ocean");
        String species = p.getString("finleySpecies", "lagon");
        boolean light = "light".equals(theme);
        // Finley smiles once today's Pomodoro is done (or one is running), sad until then
        String today = new java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).format(new java.util.Date());
        boolean happy = running || today.equals(p.getString("lastFocusDate", ""));

        RemoteViews v = new RemoteViews(context.getPackageName(), R.layout.fp_widget);
        v.setInt(R.id.widget_root, "setBackgroundResource", res(context, "fp_widget_bg_" + theme, R.drawable.fp_widget_bg_ocean));
        v.setImageViewResource(R.id.widget_finley, res(context, "fp_finley_" + species + (happy ? "_happy" : "_sad"), R.drawable.fp_finley_lagon_sad));
        int ink = light ? 0xFF0F172A : 0xFFFFFFFF;
        v.setTextColor(R.id.widget_title, ink);
        v.setTextColor(R.id.widget_chrono, ink);
        v.setTextColor(R.id.widget_sub, light ? 0xA00F172A : 0xFFC3D6E4);

        long left = running ? Math.max(0, endsAt - System.currentTimeMillis()) : remaining * 1000L;
        if (timer && running && left > 0) {
            v.setViewVisibility(R.id.widget_title, View.GONE);
            v.setViewVisibility(R.id.widget_chrono, View.VISIBLE);
            v.setChronometer(R.id.widget_chrono, SystemClock.elapsedRealtime() + left, null, true);
            v.setChronometerCountDown(R.id.widget_chrono, true);
        } else {
            v.setViewVisibility(R.id.widget_chrono, View.GONE);
            v.setViewVisibility(R.id.widget_title, View.VISIBLE);
            long s = (left + 999) / 1000;
            v.setTextViewText(R.id.widget_title, timer ? String.format("%02d:%02d", s / 60, s % 60) : streak + (streak > 1 ? " jours" : " jour"));
        }
        v.setTextViewText(R.id.widget_sub, timer
            ? "Série de " + streak + (streak > 1 ? " jours" : " jour")
            : p.getInt("focusMinutesToday", 0) + " / " + p.getInt("dailyGoalMinutes", 50) + " min, " + p.getInt("fishAlive", 0) + " poissons");

        String label = isBreak ? "Pause" : cat;
        v.setTextViewText(R.id.widget_btn, running ? "Arrêter" : "Lancer " + label);
        v.setInt(R.id.widget_btn, "setBackgroundResource", running ? R.drawable.fp_widget_btn_stop : res(context, "fp_widget_btn_" + theme, R.drawable.fp_widget_btn_ocean));
        v.setTextColor(R.id.widget_btn, running ? ink : (light ? 0xFFFFFFFF : 0xFF06223A));

        Intent toggle = new Intent(context, MainActivity.class).putExtra("action", "toggle").addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP);
        v.setOnClickPendingIntent(R.id.widget_btn, PendingIntent.getActivity(context, 1, toggle, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE));
        Intent open = new Intent(context, MainActivity.class).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP);
        v.setOnClickPendingIntent(R.id.widget_root, PendingIntent.getActivity(context, 0, open, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE));
        return v;
    }

    private static int res(Context c, String name, int fallback) {
        int id = c.getResources().getIdentifier(name, "drawable", c.getPackageName());
        return id != 0 ? id : fallback;
    }
}

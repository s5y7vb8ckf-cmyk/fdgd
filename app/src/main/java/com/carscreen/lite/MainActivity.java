package com.carscreen.lite;

import android.app.Activity;
import android.content.Intent;
import android.graphics.Color;
import android.graphics.Typeface;
import android.net.Uri;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.view.Gravity;
import android.view.View;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;
import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.Locale;

public final class MainActivity extends Activity {
    private final Handler handler = new Handler(Looper.getMainLooper());
    private TextView clock;
    private TextView date;

    private final Runnable updateTime = new Runnable() {
        @Override public void run() {
            Date now = new Date();
            clock.setText(new SimpleDateFormat("h:mm", Locale.getDefault()).format(now));
            date.setText(new SimpleDateFormat("EEEE، d MMMM", new Locale("ar"))
                    .format(now));
            handler.postDelayed(this, 30_000);
        }
    };

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        getWindow().getDecorView().setLayoutDirection(View.LAYOUT_DIRECTION_RTL);
        getWindow().setStatusBarColor(Color.rgb(12, 16, 22));
        getWindow().setNavigationBarColor(Color.rgb(12, 16, 22));
        setContentView(createDashboard());
        updateTime.run();
    }

    private View createDashboard() {
        LinearLayout page = new LinearLayout(this);
        page.setOrientation(LinearLayout.VERTICAL);
        page.setGravity(Gravity.CENTER);
        page.setPadding(dp(32), dp(16), dp(32), dp(16));
        page.setBackgroundColor(Color.rgb(12, 16, 22));

        clock = text(76, Color.WHITE, Typeface.BOLD);
        date = text(22, Color.rgb(175, 187, 201), Typeface.NORMAL);
        page.addView(clock);
        LinearLayout.LayoutParams dateParams = new LinearLayout.LayoutParams(-2, -2);
        dateParams.topMargin = dp(2);
        dateParams.bottomMargin = dp(26);
        page.addView(date, dateParams);

        LinearLayout actions = new LinearLayout(this);
        actions.setGravity(Gravity.CENTER);
        actions.setOrientation(LinearLayout.HORIZONTAL);
        addButton(actions, "الخرائط", v -> openMaps());
        addButton(actions, "الموسيقى", v -> openMusic());
        addButton(actions, "الإعدادات", v -> openSettings());
        page.addView(actions);

        TextView title = text(16, Color.rgb(116, 135, 155), Typeface.NORMAL);
        title.setText("شاشة السيارة");
        LinearLayout.LayoutParams titleParams = new LinearLayout.LayoutParams(-2, -2);
        titleParams.topMargin = dp(22);
        page.addView(title, titleParams);
        return page;
    }

    private TextView text(int size, int color, int style) {
        TextView view = new TextView(this);
        view.setTextSize(size);
        view.setTextColor(color);
        view.setTypeface(Typeface.DEFAULT, style);
        view.setGravity(Gravity.CENTER);
        return view;
    }

    private void addButton(LinearLayout row, String label, View.OnClickListener click) {
        Button button = new Button(this);
        button.setText(label);
        button.setTextSize(19);
        button.setAllCaps(false);
        button.setMinWidth(dp(150));
        button.setMinHeight(dp(64));
        button.setOnClickListener(click);
        LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(-2, dp(72));
        params.setMargins(dp(8), 0, dp(8), 0);
        row.addView(button, params);
    }

    private void openMaps() {
        try {
            startActivity(Intent.makeMainSelectorActivity(
                    Intent.ACTION_MAIN, Intent.CATEGORY_APP_MAPS));
        } catch (Exception e) {
            Toast.makeText(this, "ما فيه تطبيق خرائط مثبت", Toast.LENGTH_SHORT).show();
        }
    }

    private void openSettings() {
        try {
            startActivity(new Intent(android.provider.Settings.ACTION_SETTINGS));
        } catch (Exception e) {
            Toast.makeText(this, "تعذر فتح الإعدادات", Toast.LENGTH_SHORT).show();
        }
    }

    private void openMusic() {
        try {
            Intent intent = Intent.makeMainSelectorActivity(
                    Intent.ACTION_MAIN, Intent.CATEGORY_APP_MUSIC);
            startActivity(intent);
        } catch (Exception e) {
            Toast.makeText(this, "ما فيه مشغل موسيقى مثبت", Toast.LENGTH_SHORT).show();
        }
    }

    private int dp(int value) {
        return Math.round(value * getResources().getDisplayMetrics().density);
    }

    @Override protected void onResume() {
        super.onResume();
        handler.removeCallbacks(updateTime);
        if (clock != null) updateTime.run();
    }

    @Override protected void onPause() {
        handler.removeCallbacks(updateTime);
        super.onPause();
    }
}

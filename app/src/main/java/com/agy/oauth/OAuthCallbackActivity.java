package com.agy.oauth;

import android.app.Activity;
import android.content.ComponentName;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.os.Bundle;

import com.agy.ui.MainActivity;
import com.agy.ui.launcher.LauncherDarkActivity;
import com.agy.ui.launcher.LauncherLightActivity;

/**
 * Receives deep-link OAuth return callbacks (antigravity://oauth-success and
 * antigravity://auth-success) and forwards them to the active launcher
 * activity without creating a duplicate WebView task.
 */
public final class OAuthCallbackActivity extends Activity {

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        Intent incoming = getIntent();
        DeepLinkHandler.handleDeepLink(this, incoming, null);

        Class<?> targetClass;
        MainActivity active = MainActivity.activeActivity;
        if (active != null) {
            targetClass = active.getClass();
        } else {
            PackageManager pm = getPackageManager();
            int lightState = pm.getComponentEnabledSetting(
                    new ComponentName(this, LauncherLightActivity.class));
            targetClass = (lightState == PackageManager.COMPONENT_ENABLED_STATE_ENABLED)
                    ? LauncherLightActivity.class
                    : LauncherDarkActivity.class;
        }

        Intent forward = new Intent(this, targetClass);
        forward.setAction(Intent.ACTION_VIEW);
        if (incoming != null && incoming.getData() != null) {
            forward.setData(incoming.getData());
        }
        forward.putExtra("agy_oauth_callback", true);
        forward.addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP
                | Intent.FLAG_ACTIVITY_SINGLE_TOP
                | Intent.FLAG_ACTIVITY_NEW_TASK);
        startActivity(forward);
        overridePendingTransition(0, 0);
        finish();
    }
}

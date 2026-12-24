package com.gleec.gleecdex;

import android.annotation.SuppressLint;
import android.app.Activity;
import android.content.ClipData;
import android.content.ClipDescription;
import android.content.ClipboardManager;
import android.content.Intent;
import android.net.Uri;
import android.os.PersistableBundle;
import android.provider.Settings;
import android.view.WindowManager;

import androidx.annotation.NonNull;

import java.util.UUID;

import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/**
 * Keeps the screen on while a move code is shown, keeps secrets out of
 * screenshots and recordings, copies secrets to the clipboard and clears them
 * again, and opens the app's settings page.
 */
final class DeviceControlsChannel implements MethodChannel.MethodCallHandler {
    private static final String SECRET_COPY_ID = "com.gleec.gleecdex.SECRET_COPY_ID";

    private final Activity activity;
    private final MethodChannel channel;

    DeviceControlsChannel(@NonNull Activity activity, @NonNull BinaryMessenger messenger) {
        this.activity = activity;
        channel = new MethodChannel(messenger, "gleec.wallet/device_controls");
        channel.setMethodCallHandler(this);
    }

    @Override
    public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        switch (call.method) {
            case "keepScreenOn": {
                Boolean on = call.argument("on");
                activity.runOnUiThread(() -> {
                    if (Boolean.TRUE.equals(on)) {
                        activity.getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
                    } else {
                        activity.getWindow().clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
                    }
                    result.success(null);
                });
                break;
            }
            case "protectFromCapture": {
                Boolean on = call.argument("on");
                activity.runOnUiThread(() -> {
                    if (Boolean.TRUE.equals(on)) {
                        activity.getWindow().addFlags(WindowManager.LayoutParams.FLAG_SECURE);
                    } else {
                        activity.getWindow().clearFlags(WindowManager.LayoutParams.FLAG_SECURE);
                    }
                    result.success(null);
                });
                break;
            }
            case "copySecret":
                copySecret(call, result);
                break;
            case "clearSecret":
                clearSecret(call, result);
                break;
            case "openSettings": {
                Intent intent = new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        Uri.fromParts("package", activity.getPackageName(), null));
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                try {
                    activity.startActivity(intent);
                    result.success(true);
                } catch (RuntimeException ignored) {
                    result.success(false);
                }
                break;
            }
            default:
                result.notImplemented();
        }
    }

    // The sensitive key is inlined; Android 12L and earlier ignore it.
    @SuppressLint("InlinedApi")
    private void copySecret(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        String text = call.argument("text");
        ClipboardManager clipboard = activity.getSystemService(ClipboardManager.class);
        if (text == null || clipboard == null) {
            result.error("unavailable", "The secret could not be copied.", null);
            return;
        }
        String id = UUID.randomUUID().toString();
        PersistableBundle extras = new PersistableBundle();
        extras.putString(SECRET_COPY_ID, id);
        if (Boolean.TRUE.equals(call.argument("sensitive"))) {
            // Android 13 and later hide the text in the clipboard preview.
            extras.putBoolean(ClipDescription.EXTRA_IS_SENSITIVE, true);
        }
        ClipData clip = ClipData.newPlainText("", text);
        clip.getDescription().setExtras(extras);
        clipboard.setPrimaryClip(clip);
        result.success(id);
    }

    /** Reads the clip's description, never its text, so no "pasted" notice shows. */
    private void clearSecret(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        String id = call.argument("token");
        ClipboardManager clipboard = activity.getSystemService(ClipboardManager.class);
        if (id == null || clipboard == null) {
            result.success("left");
            return;
        }
        // Android 10 and later let only the app in focus read the clipboard.
        if (!activity.hasWindowFocus()) {
            result.success("deferred");
            return;
        }
        ClipDescription description = clipboard.getPrimaryClipDescription();
        PersistableBundle extras = description == null ? null : description.getExtras();
        if (extras == null || !id.equals(extras.getString(SECRET_COPY_ID))) {
            result.success("left");
            return;
        }
        clipboard.clearPrimaryClip();
        result.success("cleared");
    }

    void dispose() {
        channel.setMethodCallHandler(null);
    }
}

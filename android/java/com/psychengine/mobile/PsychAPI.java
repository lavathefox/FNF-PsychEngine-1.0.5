package com.psychengine.mobile;

import android.Manifest;
import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.content.res.Configuration;
import android.graphics.Rect;
import android.net.Uri;
import android.os.Build;
import android.os.Environment;
import android.os.Vibrator;
import android.provider.Settings;
import android.view.InputDevice;
import android.view.KeyEvent;
import android.view.View;
import android.view.Window;
import android.view.WindowManager;
import android.widget.Toast;
import java.io.File;
import java.util.Collections;
import org.haxe.extension.Extension;

public class PsychAPI {
	public static boolean hasStorageAccess() {
		if (Build.VERSION.SDK_INT >= 30) return Environment.isExternalStorageManager();
		if (Build.VERSION.SDK_INT >= 23) return Extension.mainActivity.checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) == PackageManager.PERMISSION_GRANTED;
		return true;
	}

	public static void requestStorageAccess() {
		final Activity activity = Extension.mainActivity;
		activity.runOnUiThread(new Runnable() {
			public void run() {
				if (Build.VERSION.SDK_INT >= 30) {
					try {
						activity.startActivity(new Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION, Uri.parse("package:" + activity.getPackageName())));
					} catch (Exception e) {
						activity.startActivity(new Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION));
					}
				} else if (Build.VERSION.SDK_INT >= 23) {
					activity.requestPermissions(new String[] { Manifest.permission.READ_EXTERNAL_STORAGE, Manifest.permission.WRITE_EXTERNAL_STORAGE }, 1);
				}
			}
		});
	}

	public static String externalRoot() {
		return Environment.getExternalStorageDirectory().getAbsolutePath();
	}

	public static String privateRoot() {
		File dir = Extension.mainActivity.getExternalFilesDir(null);
		return dir != null ? dir.getAbsolutePath() : Extension.mainActivity.getFilesDir().getAbsolutePath();
	}

	public static void setupScreen() {
		final Activity activity = Extension.mainActivity;
		activity.runOnUiThread(new Runnable() {
			public void run() {
				final Window window = activity.getWindow();
				final View view = window.getDecorView();
				window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
				if (Build.VERSION.SDK_INT >= 28) {
					WindowManager.LayoutParams attributes = window.getAttributes();
					attributes.layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES;
					window.setAttributes(attributes);
				}
				if (Build.VERSION.SDK_INT >= 29) view.setSystemGestureExclusionRects(Collections.singletonList(new Rect(0, 0, view.getWidth(), view.getHeight())));
				view.setSystemUiVisibility(View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY | View.SYSTEM_UI_FLAG_FULLSCREEN | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION | View.SYSTEM_UI_FLAG_LAYOUT_STABLE | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION);
			}
		});
	}

	public static void vibrate(int milliseconds) {
		Vibrator vibrator = (Vibrator) Extension.mainActivity.getSystemService(Context.VIBRATOR_SERVICE);
		if (vibrator != null) vibrator.vibrate(milliseconds);
	}

	public static void toast(final String message) {
		Extension.mainActivity.runOnUiThread(new Runnable() {
			public void run() {
				Toast.makeText(Extension.mainActivity, message, Toast.LENGTH_SHORT).show();
			}
		});
	}

	public static boolean hasExternalInput() {
		Configuration configuration = Extension.mainActivity.getResources().getConfiguration();
		boolean keyboardOpen = configuration.keyboard == Configuration.KEYBOARD_QWERTY && configuration.hardKeyboardHidden != Configuration.HARDKEYBOARDHIDDEN_YES;
		for (int id : InputDevice.getDeviceIds()) {
			InputDevice device = InputDevice.getDevice(id);
			if (device == null || device.isVirtual()) continue;
			int sources = device.getSources();
			if ((sources & InputDevice.SOURCE_GAMEPAD) == InputDevice.SOURCE_GAMEPAD && device.hasKeys(KeyEvent.KEYCODE_BUTTON_A)[0]) return true;
			if (keyboardOpen && (sources & InputDevice.SOURCE_KEYBOARD) == InputDevice.SOURCE_KEYBOARD && device.getKeyboardType() == InputDevice.KEYBOARD_TYPE_ALPHABETIC) return true;
		}
		return false;
	}

	public static boolean isTablet() {
		return (Extension.mainActivity.getResources().getConfiguration().screenLayout & Configuration.SCREENLAYOUT_SIZE_MASK) >= Configuration.SCREENLAYOUT_SIZE_LARGE;
	}
}

package com.example.book_swap;

import android.hardware.biometrics.BiometricManager;
import android.hardware.biometrics.BiometricPrompt;
import android.os.Build;
import android.os.Bundle;
import android.os.CancellationSignal;
import android.os.SystemClock;

import androidx.annotation.NonNull;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends FlutterActivity {

    private CancellationSignal activePrompt;

    private static final long SPLASH_DURATION = 1500L;

    private boolean nativeSplashFinished =
            Build.VERSION.SDK_INT < Build.VERSION_CODES.S;

    private MethodChannel.Result splashResult;

    private void finishNativeSplash() {
        nativeSplashFinished = true;

        if (splashResult != null) {
            splashResult.success(null);
            splashResult = null;
        }
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        final long startTime = SystemClock.uptimeMillis();

        super.onCreate(savedInstanceState);

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            getSplashScreen().setOnExitAnimationListener(splashView -> {
                long elapsedTime =
                        SystemClock.uptimeMillis() - startTime;

                long remainingTime =
                        Math.max(0L, SPLASH_DURATION - elapsedTime);

                splashView.postDelayed(() -> {
                    splashView.remove();
                    finishNativeSplash();
                }, remainingTime);
            });
        }
    }

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine engine) {

        super.configureFlutterEngine(engine);

        new MethodChannel(
                engine.getDartExecutor().getBinaryMessenger(),
                "dev.bookswap/splash"
        ).setMethodCallHandler((call, result) -> {
            if ("waitForNativeSplash".equals(call.method)) {
                if (nativeSplashFinished) {
                    result.success(null);
                } else {
                    splashResult = result;
                }
            } else {
                result.notImplemented();
            }
        });

        new MethodChannel(
                engine.getDartExecutor().getBinaryMessenger(),
                "dev.bookswap/biometric"
        ).setMethodCallHandler((call, result) -> {

            if ("getEnabled".equals(call.method)) {

                String uid = (String) call.arguments;

                result.success(
                        uid != null &&
                        getSharedPreferences(
                                "biometric_settings",
                                MODE_PRIVATE
                        ).getBoolean(uid, false)
                );

            } else if ("setEnabled".equals(call.method)) {

                String uid = call.argument("uid");
                Boolean enabled = call.argument("enabled");

                result.success(
                        uid != null &&
                        enabled != null &&
                        getSharedPreferences(
                                "biometric_settings",
                                MODE_PRIVATE
                        ).edit().putBoolean(uid, enabled).commit()
                );

            } else if ("available".equals(call.method)) {

                result.success(isBiometricAvailable());

            } else if ("cancel".equals(call.method)) {

                if (activePrompt != null) {
                    activePrompt.cancel();
                }

                result.success(true);

            } else if ("authenticate".equals(call.method)) {

                if (!isBiometricAvailable() ||
                        activePrompt != null ||
                        isFinishing() ||
                        isDestroyed() ||
                        Build.VERSION.SDK_INT < 30) {

                    result.success(false);
                    return;
                }

                authenticate(result);

            } else {

                result.notImplemented();
            }
        });
    }

    private boolean isBiometricAvailable() {

        if (Build.VERSION.SDK_INT < 30) return false;

        BiometricManager manager =
                getSystemService(BiometricManager.class);

        return manager != null &&
                manager.canAuthenticate(
                        BiometricManager.Authenticators.BIOMETRIC_STRONG
                ) == BiometricManager.BIOMETRIC_SUCCESS;
    }

    @android.annotation.TargetApi(30)
    private void authenticate(MethodChannel.Result result) {

        CancellationSignal request = new CancellationSignal();

        activePrompt = request;

        try {

            new BiometricPrompt.Builder(this)

                    .setTitle("Unlock BookSwap")

                    .setSubtitle(
                            "Verify with your enrolled biometric"
                    )

                    .setAllowedAuthenticators(
                            BiometricManager.Authenticators.BIOMETRIC_STRONG
                    )

                    .setNegativeButton(
                            "Cancel",
                            getMainExecutor(),
                            (dialog, which) ->
                                    finishPrompt(request, result, false)
                    )

                    .build()

                    .authenticate(
                            request,
                            getMainExecutor(),
                            new BiometricPrompt.AuthenticationCallback() {

                                @Override
                                public void onAuthenticationSucceeded(
                                        BiometricPrompt.AuthenticationResult verification
                                ) {

                                    finishPrompt(
                                            request,
                                            result,
                                            verification.getAuthenticationType() ==
                                                    BiometricPrompt.AUTHENTICATION_RESULT_TYPE_BIOMETRIC
                                    );
                                }

                                @Override
                                public void onAuthenticationError(
                                        int code,
                                        CharSequence message
                                ) {

                                    finishPrompt(request, result, false);
                                }
                            }
                    );

        } catch (RuntimeException failure) {

            finishPrompt(request, result, false);
        }
    }

    private void finishPrompt(
            CancellationSignal request,
            MethodChannel.Result result,
            boolean success
    ) {

        if (activePrompt != request) return;

        activePrompt = null;

        result.success(success && !request.isCanceled());
    }

    @Override
    protected void onDestroy() {

        if (activePrompt != null) {
            activePrompt.cancel();
        }

        super.onDestroy();
    }
}

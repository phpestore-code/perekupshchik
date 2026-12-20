package ru.perekupshchik.game;

import android.app.Activity;
import android.os.Bundle;
import android.view.View;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.webkit.WebChromeClient;

public class MainActivity extends Activity {
    private WebView webView;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        getWindow().getDecorView().setSystemUiVisibility(
            View.SYSTEM_UI_FLAG_FULLSCREEN
                | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                | View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                | View.SYSTEM_UI_FLAG_LAYOUT_STABLE
        );

        webView = new WebView(this);
        webView.setBackgroundColor(0xFF0B1422);
        webView.setVerticalScrollBarEnabled(false);
        webView.setHorizontalScrollBarEnabled(false);
        webView.setOverScrollMode(View.OVER_SCROLL_NEVER);
        webView.setWebViewClient(new WebViewClient() {
            @Override public boolean shouldOverrideUrlLoading(WebView view, String url) { return true; }
            @Override public android.webkit.WebResourceResponse shouldInterceptRequest(WebView view, String url) {
                String origin = "https://appassets.androidplatform.net/assets/";
                if (!url.startsWith(origin)) return null;
                String file = url.substring(origin.length());
                if (file.equals("index.html") || file.equals("online.js")) {
                    try {
                        return new android.webkit.WebResourceResponse(file.endsWith(".js") ? "application/javascript" : "text/html", "UTF-8", getAssets().open(file));
                    } catch (java.io.IOException ignored) {}
                }
                return new android.webkit.WebResourceResponse("text/plain", "UTF-8", null);
            }
        });
        webView.setWebChromeClient(new WebChromeClient());

        WebSettings settings = webView.getSettings();
        settings.setJavaScriptEnabled(true);
        settings.setDomStorageEnabled(true);
        settings.setSupportZoom(false);
        settings.setBuiltInZoomControls(false);
        settings.setDisplayZoomControls(false);
        settings.setAllowFileAccess(false);
        settings.setAllowContentAccess(false);

        setContentView(webView);
        webView.loadUrl("https://appassets.androidplatform.net/assets/index.html");
    }

    @Override
    public void onBackPressed() {
        if (webView != null) {
            webView.evaluateJavascript(
                "(function(){if(window.onlineGame && window.onlineGame.back())return 'online';var folder=document.querySelector('#appLauncher.folder-open');" +
                "if(folder){if(typeof closeFolder==='function')closeFolder();return 'folder';}" +
                "if(document.getElementById('screen').style.display!=='none'){" +
                "if(typeof returnTo==='function')returnTo();return 'screen';}return 'home';})()",
                null
            );
        } else {
            super.onBackPressed();
        }
    }

    @Override
    protected void onPause() {
        if (webView != null) {
            webView.evaluateJavascript(
                "if(typeof updateEnergy==='function')updateEnergy();" +
                "if(typeof save==='function')save();",
                null
            );
        }
        super.onPause();
    }

    @Override
    protected void onDestroy() {
        if (webView != null) {
            webView.destroy();
            webView = null;
        }
        super.onDestroy();
    }
}


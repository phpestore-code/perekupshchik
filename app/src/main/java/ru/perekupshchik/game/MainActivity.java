package ru.perekupshchik.game;

import android.os.Bundle;
import android.view.*;
import android.webkit.*;
import android.widget.*;
import android.graphics.Color;
import java.util.*;
import org.godotengine.godot.Godot;
import org.godotengine.godot.GodotActivity;
import org.godotengine.godot.plugin.*;

public final class MainActivity extends GodotActivity {
    private WebView phone;
    private FrameLayout layer;
    private Button toggle;
    private boolean ready;
    private String destination="phone";
    private volatile boolean showing;
    private volatile String status="100 000 ₽|0|0";
    private static final String PAGE="file:///android_asset/index.html";

    public final class DistrictBridge extends GodotPlugin {
        public DistrictBridge(Godot engine){ super(engine); }
        @Override public String getPluginName(){ return "DistrictBridge"; }
        @UsedByGodot public void visit(String app){ runOnUiThread(() -> openPhone(app)); }
        @UsedByGodot public boolean visible(){ return showing; }
        @UsedByGodot public String info(){ return status; }
    }

    @Override public Set<GodotPlugin> getHostPlugins(Godot engine){
        return Collections.singleton(new DistrictBridge(engine));
    }

    private int dp(int n){return Math.round(n*getResources().getDisplayMetrics().density);}
    @Override protected void onCreate(Bundle state){
        getIntent().removeExtra("command_line_params");
        getIntent().removeExtra("new_launch_requested");
        super.onCreate(state);
        layer=new FrameLayout(this);
        phone=new WebView(this);
        phone.setBackgroundColor(Color.rgb(10,18,33));
        WebSettings settings=phone.getSettings();
        settings.setJavaScriptEnabled(true);
        settings.setDomStorageEnabled(true);
        settings.setAllowFileAccess(true);
        settings.setAllowContentAccess(false);
        settings.setBlockNetworkLoads(true);
        phone.setWebChromeClient(new WebChromeClient());
        phone.addJavascriptInterface(new Object(){
            @JavascriptInterface public void exitToWorld(){ runOnUiThread(() -> { if(showing)closePhone(); }); }
            @JavascriptInterface public void sync(String summary){ if(summary!=null && summary.length()<120)status=summary; }
        },"DistrictState");
        phone.setWebViewClient(new WebViewClient(){
            @Override public boolean shouldOverrideUrlLoading(WebView w,WebResourceRequest r){return true;}
            @Override public void onPageFinished(WebView view,String url){
                if(!PAGE.equals(url))return;
                view.evaluateJavascript("(()=>{const report=()=>DistrictState.sync([fmt(game.bank),game.properties.length,life.car+1].join('|'));report();setInterval(report,600);document.title='Перекупщик 5.0.1';})()",null);
                ready=true;
                if(showing)navigate();
            }
        });
        FrameLayout.LayoutParams web=new FrameLayout.LayoutParams(-1,-1);
        web.topMargin=0;
        layer.addView(phone,web);
        phone.setVisibility(View.GONE);
        toggle=new Button(this);
        toggle.setText("Телефон");
        toggle.setAllCaps(false);
        toggle.setTextSize(14);
        toggle.setPadding(dp(8),0,dp(8),0);
        toggle.setTextColor(Color.rgb(255,221,146));
        android.graphics.drawable.GradientDrawable pill=new android.graphics.drawable.GradientDrawable();
        pill.setColor(Color.rgb(17,32,49));pill.setStroke(dp(1),Color.rgb(195,153,83));pill.setCornerRadius(dp(22));
        toggle.setBackground(pill);
        toggle.setOnClickListener(v->{if(showing)closePhone();else openPhone("phone");});
        FrameLayout.LayoutParams button=new FrameLayout.LayoutParams(dp(110),dp(44),Gravity.TOP|Gravity.END);
        button.topMargin=dp(12);button.rightMargin=dp(12);
        layer.addView(toggle,button);
        addContentView(layer,new ViewGroup.LayoutParams(-1,-1));
        phone.loadUrl(PAGE);
    }
    private void navigate(){
        phone.evaluateJavascript("openApp("+org.json.JSONObject.quote(destination)+")",null);
    }
    private void openPhone(String app){
        if(phone==null)return;
        showing=true;destination=app;toggle.setVisibility(View.GONE);
        toggle.setText("В город");
        layer.setBackgroundColor(Color.rgb(10,18,33));
        phone.setVisibility(View.VISIBLE);
        phone.requestFocus();
        if(ready)navigate();
    }
    private void closePhone(){
        showing=false;toggle.setVisibility(View.VISIBLE);
        if(ready)phone.evaluateJavascript("save();home(false)",null);
        phone.setVisibility(View.GONE);
        layer.setBackgroundColor(Color.TRANSPARENT);toggle.setText("Телефон");
    }
    @Override public void onBackPressed(){
        if(showing)closePhone();else openPhone("phone");
    }
    @Override protected void onPause(){
        if(ready&&phone!=null)phone.evaluateJavascript("updateEnergy();save()",null);
        super.onPause();
    }
    @Override protected void onDestroy(){
        if(phone!=null){layer.removeView(phone);phone.destroy();phone=null;}
        super.onDestroy();
    }
}

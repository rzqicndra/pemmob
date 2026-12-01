package id.donordarah.mobile;

import android.app.Activity;
import android.content.Intent;
import android.content.SharedPreferences;
import android.database.Cursor;
import android.net.Uri;
import android.os.Bundle;
import android.provider.OpenableColumns;
import android.security.keystore.KeyGenParameterSpec;
import android.security.keystore.KeyProperties;
import android.util.Base64;
import android.view.WindowManager;
import androidx.annotation.NonNull;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import java.security.KeyStore;
import java.util.HashMap;
import java.util.Map;
import java.util.concurrent.Executors;
import java.util.concurrent.ExecutorService;
import javax.crypto.Cipher;
import javax.crypto.KeyGenerator;
import javax.crypto.SecretKey;
import javax.crypto.spec.GCMParameterSpec;

public class MainActivity extends FlutterActivity {
    private static final String ALIAS = "donor_darah_session_v1";
    private static final int PICK = 402, SAVE = 403, MAX = 4 * 1024 * 1024;
    private final ExecutorService files = Executors.newSingleThreadExecutor();
    private MethodChannel.Result pending;
    private byte[] document;

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_SECURE);
    }
    private SharedPreferences prefs() { return getSharedPreferences("portal", MODE_PRIVATE); }
    private SecretKey deviceKey() throws Exception {
        KeyStore ks = KeyStore.getInstance("AndroidKeyStore");
        ks.load(null);
        if (ks.containsAlias(ALIAS)) return (SecretKey) ks.getKey(ALIAS, null);
        KeyGenerator gen = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore");
        gen.init(new KeyGenParameterSpec.Builder(ALIAS, KeyProperties.PURPOSE_ENCRYPT | KeyProperties.PURPOSE_DECRYPT)
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM).setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE).build());
        return gen.generateKey();
    }
    private String b64(byte[] b) { return Base64.encodeToString(b,Base64.NO_WRAP); }
    @Override public void configureFlutterEngine(@NonNull FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        new MethodChannel(engine.getDartExecutor().getBinaryMessenger(),"donordarah/device").setMethodCallHandler((call,result) -> {
            try {
                switch(call.method) {
                    case "isEmulator":
                        result.success(android.os.Build.MODEL.contains("sdk_gphone")
                                || android.os.Build.PRODUCT.startsWith("sdk")
                                || android.os.Build.HARDWARE.equals("ranchu")
                                || android.os.Build.HARDWARE.equals("goldfish"));
                        break;
                    case "readSession": {
                        String val=prefs().getString("session",null);
                        if(val==null){result.success(null);break;}
                        try {
                            String[] parts=val.split("\\.",2);
                            Cipher c=Cipher.getInstance("AES/GCM/NoPadding");
                            c.init(Cipher.DECRYPT_MODE,deviceKey(),new GCMParameterSpec(128,Base64.decode(parts[0],Base64.DEFAULT)));
                            result.success(new String(c.doFinal(Base64.decode(parts[1],Base64.DEFAULT)),StandardCharsets.UTF_8));
                        } catch(Exception invalid){prefs().edit().remove("session").apply();result.success(null);}
                        break;
                    }
                    case "writeSession": {
                        Cipher c=Cipher.getInstance("AES/GCM/NoPadding");
                        c.init(Cipher.ENCRYPT_MODE,deviceKey());
                        String value=b64(c.getIV())+"."+b64(c.doFinal(((String)call.arguments).getBytes(StandardCharsets.UTF_8)));
                        if(!prefs().edit().putString("session",value).commit())throw new IOException();
                        result.success(null);break;
                    }
                    case "clearSession":
                        if(!prefs().edit().remove("session").commit())throw new IOException();
                        result.success(null);break;
                    case "organizationLink": {
                        Uri uri=Uri.parse((String)call.arguments);
                        if(!"https".equals(uri.getScheme())||uri.getHost()==null||uri.getUserInfo()!=null)throw new IOException();
                        startActivity(new Intent(Intent.ACTION_VIEW,uri));result.success(null);break;
                    }
                    case "maps": {
                        Uri uri=Uri.parse("https://www.google.com/maps/search/").buildUpon().appendQueryParameter("api","1").appendQueryParameter("query",(String)call.arguments).build();
                        startActivity(new Intent(Intent.ACTION_VIEW,uri));result.success(null);break;
                    }
                    case "pickFile":
                    case "savePdf": {
                        if(pending!=null){result.error("busy","Selesaikan pilihan berkas saat ini.",null);break;}
                        boolean saving=call.method.equals("savePdf");
                        Intent intent=new Intent(saving?Intent.ACTION_CREATE_DOCUMENT:Intent.ACTION_OPEN_DOCUMENT);
                        intent.addCategory(Intent.CATEGORY_OPENABLE);
                        intent.setType(saving?"application/pdf":"*/*");
                        if(saving){document=call.argument("bytes");intent.putExtra(Intent.EXTRA_TITLE,(String)call.argument("name"));}
                        else intent.putExtra(Intent.EXTRA_MIME_TYPES,new String[]{"application/pdf","image/png","image/jpeg"});
                        pending=result;startActivityForResult(intent,saving?SAVE:PICK);break;
                    }
                    default: result.notImplemented();
                }
            } catch(Exception e) {
                if(result==pending){pending=null;document=null;}
                result.error("device","Operasi perangkat belum berhasil.",null);
            }
        });
    }
    @Override protected void onActivityResult(int request,int code,Intent intent) {
        super.onActivityResult(request,code,intent);
        if(request!=PICK && request!=SAVE)return;
        MethodChannel.Result result=pending;byte[] data=document;pending=null;document=null;
        if(result==null)return;
        if(code!=Activity.RESULT_OK||intent==null||intent.getData()==null){result.success(null);return;}
        Uri uri=intent.getData();
        files.execute(()->{
            try {
                if(request==SAVE){
                    try(OutputStream out=getContentResolver().openOutputStream(uri,"wt")){if(out==null)throw new IOException();out.write(data);}
                    runOnUiThread(()->result.success(true));return;
                }
                ByteArrayOutputStream out=new ByteArrayOutputStream();
                try(InputStream in=getContentResolver().openInputStream(uri)){
                    if(in==null)throw new IOException();
                    byte[] block=new byte[8192];int n;
                    while((n=in.read(block))!=-1){if(out.size()+n>MAX)throw new IOException();out.write(block,0,n);}
                }
                String name="Lampiran";
                try(Cursor c=getContentResolver().query(uri,new String[]{OpenableColumns.DISPLAY_NAME},null,null,null)){
                    if(c!=null && c.moveToFirst() && !c.isNull(0))name=c.getString(0);
                }
                Map<String,Object> value=new HashMap<>();value.put("name",name);value.put("bytes",out.toByteArray());
                runOnUiThread(()->result.success(value));
            }catch(Exception e){runOnUiThread(()->result.error("file","Periksa izin berkas dan batas 4 MB.",null));}
        });
    }
    @Override protected void onDestroy(){files.shutdown();super.onDestroy();}
}

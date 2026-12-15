package io.github.jumaoli.aikey.hook;

import de.robv.android.xposed.IXposedHookLoadPackage;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.callbacks.XC_LoadPackage;

/** xposed_init 里登记的入口：只在 system_server 里干活。 */
public class HookEntry implements IXposedHookLoadPackage {

    @Override
    public void handleLoadPackage(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            if (lpparam == null) {
                return;
            }
            if ("com.miui.securitycore".equals(lpparam.packageName)) {
                AiKeySettingsInject.install(lpparam.classLoader);
                return;
            }
            if (!"android".equals(lpparam.packageName)) {
                return;
            }
            XposedBridge.log("AIKey: loading in " + lpparam.processName);
            MiuiRuleGuard.install(lpparam.classLoader);
            KeyHook.install(lpparam.classLoader);
        } catch (Throwable t) {
            XposedBridge.log(t);
        }
    }
}

package r1.uninst;

import android.content.Intent;
import android.content.pm.IPackageDeleteObserver2;
import android.content.pm.IPackageManager;
import android.content.pm.VersionedPackage;
import android.os.IBinder;
import android.os.ServiceManager;

import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;

/** Uninstalls a system package for one user by calling the package service directly. */
public final class Main {
    private static final int DELETE_KEEP_DATA = 0x00000001;
    private static final int DELETE_SYSTEM_APP = 0x00000004;
    private static final long VERSION_CODE_HIGHEST = -1L;

    public static final class Obs extends IPackageDeleteObserver2.Stub {
        final CountDownLatch done = new CountDownLatch(1);
        int code = Integer.MIN_VALUE;
        String msg = null;

        @Override
        public void onPackageDeleted(String packageName, int returnCode, String message) {
            synchronized (this) { code = returnCode; msg = message; }
            done.countDown();
        }

        @Override
        public void onUserActionRequired(Intent intent) {
            synchronized (this) { msg = "USER_ACTION_REQUIRED: " + intent; }
            done.countDown();
        }
    }

    public static void main(String[] argv) {
        try {
            if (argv.length >= 2) {
                run(argv[0], Integer.parseInt(argv[1]), argv.length > 2 && "-k".equals(argv[2]));
            } else {
                System.out.println("usage: <package> <userId> [-k]");
            }
        } catch (Throwable t) {
            System.out.println("ERROR: " + t);
        }
    }

    static void run(String pkg, int userId, boolean keepData) throws Exception {
        IBinder binder = ServiceManager.getService("package");
        if (binder == null) {
            System.out.println("ERROR: package service not found");
            return;
        }
        IPackageManager pm = IPackageManager.Stub.asInterface(binder);
        System.out.println("uid=" + android.os.Process.myUid()
                + " available before=" + pm.isPackageAvailable(pkg, userId));
        int flags = DELETE_SYSTEM_APP | (keepData ? DELETE_KEEP_DATA : 0);
        Obs obs = new Obs();
        pm.deletePackageVersioned(new VersionedPackage(pkg, VERSION_CODE_HIGHEST), obs, userId, flags);
        if (!obs.done.await(120, TimeUnit.SECONDS)) {
            System.out.println("RESULT: TIMEOUT waiting for the installer");
            return;
        }
        synchronized (obs) {
            System.out.println("RESULT: returnCode=" + obs.code + " msg=" + obs.msg);
        }
        System.out.println("available after=" + pm.isPackageAvailable(pkg, userId));
    }
}

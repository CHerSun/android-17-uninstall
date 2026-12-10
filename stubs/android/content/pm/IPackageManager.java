package android.content.pm;
public interface IPackageManager extends android.os.IInterface {
    boolean isPackageAvailable(String packageName, int userId) throws android.os.RemoteException;
    void deletePackageVersioned(VersionedPackage versionedPackage, IPackageDeleteObserver2 observer, int userId, int deleteFlags) throws android.os.RemoteException;
    abstract static class Stub extends android.os.Binder implements IPackageManager {
        public static IPackageManager asInterface(android.os.IBinder obj) { return null; }
    }
}

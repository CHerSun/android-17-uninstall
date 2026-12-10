package android.content.pm;
public interface IPackageDeleteObserver2 extends android.os.IInterface {
    void onUserActionRequired(android.content.Intent intent);
    void onPackageDeleted(String packageName, int returnCode, String msg);
    abstract static class Stub extends android.os.Binder implements IPackageDeleteObserver2 {}
}

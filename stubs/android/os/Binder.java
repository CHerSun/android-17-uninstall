package android.os;
public class Binder implements IBinder {
    public void attachInterface(IInterface owner, String descriptor) {}
    public IBinder asBinder() { return this; }
}

package android.content;
public class Intent {
    public Intent(String action) {}
    public Intent setType(String type) { return this; }
    public Intent putExtra(String name, String value) { return this; }
    public Intent addFlags(int flags) { return this; }
    public static Intent createChooser(Intent target, CharSequence title) { return null; }
}

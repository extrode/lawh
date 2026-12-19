import ctypes, locale
for l in ("en_US.UTF-8", "C.UTF-8"):
    try:
        locale.setlocale(locale.LC_ALL, l); used = l; break
    except locale.Error: pass
g = ctypes.CDLL("libglib-2.0.so.0")
g.g_utf8_collate_key_for_filename.restype = ctypes.c_void_p
g.g_utf8_collate_key_for_filename.argtypes = [ctypes.c_char_p, ctypes.c_ssize_t]
def key(s):
    p = g.g_utf8_collate_key_for_filename(s.encode(), -1)
    k = ctypes.string_at(p); return k
n = [x for x in open("/tmp/names.txt", encoding="utf-8").read().split("\n") if x]
import sys; sys.stderr.write("locale " + used + "\n")
print("\n".join(sorted(n, key=key)))

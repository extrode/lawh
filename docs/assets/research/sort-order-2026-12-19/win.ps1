$OutputEncoding = [Console]::OutputEncoding = [Text.Encoding]::UTF8
Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices; using System.Collections.Generic;
public class L : IComparer<string> {
  [DllImport("shlwapi.dll", CharSet=CharSet.Unicode)] public static extern int StrCmpLogicalW(string a, string b);
  public int Compare(string a, string b) { return StrCmpLogicalW(a, b); }
}
"@
$n = [IO.File]::ReadAllLines("$HOME\names.txt", [Text.Encoding]::UTF8)
$l = New-Object 'System.Collections.Generic.List[string]'
$n | ForEach-Object { $l.Add($_) }
$l.Sort([L]::new())
[IO.File]::WriteAllLines("$HOME\win.txt", $l, (New-Object Text.UTF8Encoding $false))

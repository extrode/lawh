# macOS Arabic menu names (decision 015, 6f)

Lawh's `src/kit/locales/ar.ftl` menu strings against macOS 26's own Arabic, read on this Mac on 2026-12-20 with
`plutil -p` from AppKit's `MenuCommands.loctable`, `Services.loctable`, `Undo.loctable`
(`/System/Library/Frameworks/AppKit.framework/Versions/C/Resources/`) and, for the app menu items AppKit has no string
for (About, Hide, Hide Others, Quit, Edit, Zoom), Apple's own app template as shipped in
`/System/Applications/Chess.app/Contents/Resources/MainMenu.loctable` (`app` there is "الشطرنج").

| English | macOS Arabic | Source | Lawh before | Now |
|---|---|---|---|---|
| About {app} | حول {app} | Chess `58` | حول { $app } | same |
| Settings… | الإعدادات… | MenuCommands | الإعدادات… | same |
| Services | الخدمات | Chess `130` (AppKit's Services.loctable: خدمات) | الخدمات | same |
| Hide {app} | إخفاء {app} | Chess `134` | إخفاء { $app } | same |
| Hide Others | إخفاء الأخرى | Chess `145` | إخفاء الآخرين | **إخفاء الأخرى** |
| Show All | إظهار الكل | Chess `150`, Common | إظهار الكل | same |
| Quit {app} | إنهاء {app} | Chess `136` | إنهاء { $app } | same |
| Edit | تعديل | Chess `200530`, TextEdit | تحرير | **تعديل** |
| Undo | تراجع | Chess, Undo `&Undo` | تراجع | same |
| Redo | إعادة | Chess, Undo `&Redo` | إعادة | same |
| Cut | قص | MenuCommands | قص | same |
| Copy | نسخ | MenuCommands | نسخ | same |
| Paste | لصق | MenuCommands | لصق | same |
| Delete | حذف | MenuCommands | حذف | same |
| Select All | تحديد الكل | MenuCommands | تحديد الكل | same |
| Window | نافذة | MenuCommands | نافذة | same |
| Minimize | تصغير | MenuCommands | تصغير | same |
| Zoom | تكبير/تصغير | Chess `646` | تكبير/تصغير | same |
| Bring All to Front | إحضار الكل إلى الأمام | MenuCommands | إحضار الكل إلى الأمام | same |
| Enter Full Screen | الدخول إلى وضع ملء الشاشة | MenuCommands | (no string; AppKit adds the item itself) | — |
| File / View / Help | ملف / عرض / مساعدة | MenuCommands | (no string in the kit) | — |

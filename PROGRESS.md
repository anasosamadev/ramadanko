# رمضانكو — حالة العمل

تطبيق ألعاب رمضان، Godot 4.8 (GDScript)، شاشة أفقية 1920x1080.

## المراحل
- [x] **١ — الهيكل + السلم والتعبان** (منشور: APK + GitHub Pages)
- [ ] ٢ — لودو
- [ ] ٣ — دومينو + طاولة
- [ ] ٤ — شطرنج
- [ ] ٥ — أونلاين لكل الألعاب + نسخة موقّعة نهائية

## بنية المشروع
```
project.godot            إعدادات (canvas_items / aspect=keep / gl_compatibility / ETC2 للأندرويد)
scenes/Main.tscn         المشهد الوحيد (Control + scripts/main.gd)
scripts/main.gd          شل التطبيق: خلفية، فينييت، تبديل الشاشات، معالجة أوامر الاختبار
scripts/ui/ui_kit.gd     class_name UIKit — كل عناصر الواجهة المشتركة (خطوط، أزرار، بانلات، توهج)
scripts/ui/menu.gd       الشاشة الرئيسية (فوانيس، كروت الألعاب، شاشة الإعداد)
scripts/games/snakes/snakes_game.gd   لعبة السلم والتعبان كاملة
tools/gen_art.py         توليد كل الجرافيك (خشب، قطع، زهر، سلالم، تعابين، فوانيس) — numpy+PIL
tools/gen_icons_fix.py   أيقونات الشطرنج/الطاولة
tools/gen_audio.py       توليد كل الأصوات (WAV) + فينييت
assets/art, assets/audio, assets/fonts (Lalezar + Cairo + Alexandria + Amiri, OFL)
```

## كيف تبني
```bash
GOD=/workspace/bin/Godot_v4.8-stable_linux.x86_64
$GOD --headless --path . --import
$GOD --headless --path . --export-debug "Android" build/ramadanko.apk
```
SDK: `/tmp/android/sdk` + JDK17 `/tmp/android/jdk17` (في ~/.config/godot/editor_settings-4.8.tres).
أدوات أندرويد محتاجة build-tools 36.1.0 (Godot 4.8 يطلبها).

## لقطات/اختبار
```bash
xvfb-run -a -s "-screen 0 1920x1080x24" $GOD --path . --rendering-driver opengl3 -- --shot=menu
xvfb-run -a ... -- --shot=snakes          # لوحة في نص اللعب
xvfb-run -a ... -- --shot=snakes_win      # شاشة الفوز
xvfb-run -a ... -- --play=40              # لعبة بوت ضد بوت ٤٠ ثانية + لوج
```

## قواعد السلم والتعبان المنفَّذة
سلالم: 1→38, 4→14, 9→31, 21→42, 28→84, 36→44, 51→67, 71→91, 80→100
تعابين: 16→6, 33→7, 47→26, 49→11, 62→19, 87→24, 93→73, 95→75, 98→78
٦ = دور إضافي (بحد أقصى ٣ ستات)، لازم رقم مظبوط للوصول ١٠٠.

## ملاحظات للنشر
- النشر على GitHub Pages من مجلد `docs` في فرع `main`.
- الـAPK جوه `docs/apk/ramadanko.apk` (بيزيد حجم الريبو ٣٢ ميجا كل نسخة — لو كترت، الأفضل GitHub Releases).
- الـAPK موقّع بمفتاح debug. للنسخة النهائية: اعمل release keystore وحطه في export_presets.cfg.

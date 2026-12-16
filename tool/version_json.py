#!/usr/bin/env python3
"""يكتب إثبات النشر في `dist/version.json` (بند §١٥).

الملف اللي بيتنشر على اللايف مالوش أي حاجة تربطه بالكوميت اللي اتبنى منه،
فأي حد بيسأل «اللي على اللايف ده كود إيه؟» مكانش يلاقي إجابة. السكربت ده
بيسيب كل الحقول القديمة زي ما هي بالحرف وبيضيف حقلين بس:

  git_sha      كوميت اللي اتبنى منه النشر (كامل)
  deployed_at  وقت البناء UTC بصيغة ISO 8601

الحقول القديمة مش بتتلمس: تطبيق الاستقبال بيقرا منها versionCode و
minVersionCode و apkUrl و notesAr في شاشة التحديث، ولو اتغيّر أي واحد
منهم التطبيق بيفقد التحديث.

الووركفلو بيقارن `git_sha` بالكوميت بعد النشر، فأي نشر مش مطابق بيفشل.

الاستخدام: python3 tool/version_json.py <git-sha> [path]
"""

import datetime
import json
import pathlib
import sys

DEFAULT_PATH = 'dist/version.json'


def main() -> int:
    if len(sys.argv) not in (2, 3):
        print('الاستخدام: python3 tool/version_json.py <git-sha> [path]', file=sys.stderr)
        return 2

    sha = sys.argv[1].strip()
    if len(sha) < 7:
        print(f'git sha مش صالح: {sha!r}', file=sys.stderr)
        return 2

    path = pathlib.Path(sys.argv[2] if len(sys.argv) == 3 else DEFAULT_PATH)
    if not path.is_file():
        print(f'مفيش {path} — البناء مطلعش version.json، مش هكتب ملف ناقص', file=sys.stderr)
        return 1

    try:
        data = json.loads(path.read_text(encoding='utf-8'))
    except ValueError as exc:
        print(f'{path} مش JSON صالح: {exc}', file=sys.stderr)
        return 1
    if not isinstance(data, dict):
        print(f'{path} مش كائن JSON — مش هعدّله', file=sys.stderr)
        return 1

    data['git_sha'] = sha
    data['deployed_at'] = (
        datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')
    )

    path.write_text(
        json.dumps(data, ensure_ascii=False, indent=2) + '\n',
        encoding='utf-8',
    )
    print(path.read_text(encoding='utf-8'), end='')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())

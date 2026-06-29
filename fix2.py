import os
import re

filepath = r'c:\FlutterProject\aarogyam\lib\screens\dashboard\health_analytics_screen.dart'
with open(filepath, 'r', encoding='utf-8') as f:
    content = f.read()

new_content = re.sub(r'\bprint\(', r'debugPrint(', content)
if 'debugPrint(' in new_content and 'package:flutter/foundation.dart' not in new_content:
    new_content = "import 'package:flutter/foundation.dart';\n" + new_content

if new_content != content:
    with open(filepath, 'w', encoding='utf-8') as f:
        f.write(new_content)
    print(f'Updated {filepath}')

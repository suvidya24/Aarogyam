import os
import re

directory = r'c:\FlutterProject\aarogyam'

for root, _, files in os.walk(directory):
    for file in files:
        if file.endswith('.dart'):
            filepath = os.path.join(root, file)
            with open(filepath, 'r', encoding='utf-8') as f:
                content = f.read()
            
            new_content = content
            
            # Fix withOpacity
            new_content = re.sub(r'\.withOpacity\((.*?)\)', r'.withValues(alpha: \1)', new_content)
            
            # Fix translate
            new_content = re.sub(r'\.translate\(', r'.translateByDouble(', new_content)
            
            # Fix avoid_print in tests
            if 'test\\' in filepath or 'test/' in filepath:
                new_content = re.sub(r'\bprint\(', r'debugPrint(', new_content)
                if 'debugPrint(' in new_content and 'package:flutter/foundation.dart' not in new_content:
                    import_statement = "import 'package:flutter/foundation.dart';\n"
                    if import_statement not in new_content:
                        new_content = import_statement + new_content

            if new_content != content:
                with open(filepath, 'w', encoding='utf-8') as f:
                    f.write(new_content)
                print(f'Updated {filepath}')

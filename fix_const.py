import os
import re

directory = r'c:\FlutterProject\aarogyam\lib\screens\dashboard'

for filename in os.listdir(directory):
    if filename.endswith(".dart"):
        file_path = os.path.join(directory, filename)
        with open(file_path, 'r', encoding='utf-8') as f:
            content = f.read()

        # Fix const AdminTheme.bgStart -> AdminTheme.bgStart
        new_content = re.sub(r'const\s+AdminTheme\.bgStart', 'AdminTheme.bgStart', content)
        new_content = re.sub(r'const\s+AdminTheme\.bgSoft', 'AdminTheme.bgSoft', new_content)
        new_content = re.sub(r'const\s+AdminTheme\.bgEnd', 'AdminTheme.bgEnd', new_content)

        if content != new_content:
            with open(file_path, 'w', encoding='utf-8') as f:
                f.write(new_content)
            print(f"Fixed {filename}")

print("Done")

import json
import subprocess
import sys

work, out, *names = sys.argv[1:]
width, height, margin, shadow = 2400, 2100, 24, 60
corners = json.load(open(f'{work}/{names[0]}.json'))
alpha = subprocess.run(['ffmpeg', '-v', 'error', '-i', f'{work}/{names[0]}.png', '-vf', 'alphaextract,format=gray', '-f', 'rawvideo', '-'], capture_output=True, check=True).stdout
rows = [y for y in range(height) if max(alpha[y * width:(y + 1) * width]) > 128]
columns = [x for x in range(width) if max(alpha[x::width]) > 128]
left, top = columns[0] - margin, rows[0] - margin
across, down = columns[-1] + 1 + margin - left, min(height, rows[-1] + 1 + shadow) - top
moved = [[round((x * width - left) / across, 5), round((y * height - top) / down, 5)] for x, y in corners]
json.dump(moved, open(f'{out}/{names[0]}.json', 'w'))
for name in names:
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', f'{work}/{name}.png', '-vf', f'crop={across}:{down}:{left}:{top}', f'{work}/{name}-trimmed.png'], check=True)
    subprocess.run(['cwebp', '-quiet', '-q', '88', '-alpha_q', '95', f'{work}/{name}-trimmed.png', '-o', f'{out}/{name}.webp'], check=True)

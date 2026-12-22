import concurrent.futures, json, pathlib, subprocess, sys

site = pathlib.Path(__file__).resolve().parent.parent
media = site / 'src' / 'footage'
camera = site.parent / 'build' / 'camera'
takes = pathlib.Path(sys.argv[1]).expanduser().resolve()
work = site.parent / 'build' / 'render'
FPS = 60
REST_HEIGHT = 80
SPARE = 12
EDGE = 'pad=iw:ih+24:0:24:color=black@1.0'
SONG = 'scale=1800:840:flags=lanczos'

def ffmpeg(*args, **kwargs):
    return subprocess.run(['ffmpeg', '-v', 'error', '-y', *map(str, args)], check=True, **kwargs)

def card_heights(take):
    raw = ffmpeg('-i', take, '-vf', f'fps={FPS},format=yuva444p,crop=4:1120:1200:0,alphaextract,scale=2:560,format=gray', '-f', 'rawvideo', '-', capture_output=True).stdout
    size = 2 * 560
    return [sum(1 for y in range(0, 560) if raw[f + y * 2] > 127) for f in range(0, len(raw), size)]

def cover_shows(take):
    raw = ffmpeg('-i', take, '-vf', f'fps={FPS},crop=90:60:664:34,scale=9:6,format=gray', '-f', 'rawvideo', '-', capture_output=True).stdout
    return [max(raw[f:f + 54]) > 30 for f in range(0, len(raw), 54)]

def last_with_cover(shows, start, end):
    frame = int(start * FPS)
    while frame < int(end * FPS) and shows[frame]:
        frame += 1
    return frame / FPS - 0.1

def first_change(heights, start, end, moved):
    for frame in range(int(start * FPS), int(end * FPS)):
        if moved(heights[frame]):
            return frame / FPS
    raise SystemExit(f'nothing moved between {start} and {end}')

def encode(source, name, starts, filters='null', crf=33):
    keys = ','.join(f'{s:.4f}' for s in starts)
    ffmpeg('-i', source, '-vf', filters, '-r', FPS, '-an', '-c:v', 'libvpx-vp9', '-pix_fmt', 'yuva420p', '-crf', crf, '-b:v', 0, '-row-mt', 1, '-cpu-used', 5, '-auto-alt-ref', 0, '-force_key_frames', keys, media / f'{name}.webm')
    ffmpeg('-i', source, '-vf', f'{filters},format=bgra', '-r', FPS, '-an', '-c:v', 'hevc_videotoolbox', '-alpha_quality', 0.6, '-q:v', 48, '-tag:v', 'hvc1', '-force_key_frames', keys, '-movflags', '+faststart', media / f'{name}.mov')

def still(source, at, name, filters='null'):
    frame = work / f'{name}.png'
    ffmpeg('-ss', at, '-i', source, '-vf', filters, '-frames:v', 1, '-update', 1, frame)
    subprocess.run(['cwebp', '-quiet', '-q', '86', str(frame), '-o', str(media / f'{name}.webp')], check=True)

def song(index, take, marks, heights, shows):
    at = lambda name: marks[f'{index}.{name}']
    following = marks.get(f'{index + 1}.arrive', marks['end'])
    closing = lambda start, end: first_change(heights, start, end, lambda h: h < 465)
    opening = lambda start, end: first_change(heights, start, end, lambda h: h > REST_HEIGHT)
    spans = {
        'arrive': (at('arrive'), at('pause') - 0.2),
        'pause': (at('pause'), at('pausedLeave')),
        'pausedLeave': (closing(at('pausedLeave'), at('pausedRest')), last_with_cover(shows, at('pausedLeave') + 0.6, at('pausedReach'))),
        'pausedReach': (opening(at('pausedReach'), at('play')), at('pausedHeld') + 0.2),
        'play': (at('play'), at('previous') - 0.2),
        'previous': (at('previous'), at('leave')),
        'leave': (closing(at('leave'), at('rest')), at('rest')),
        'rest': (at('rest'), at('reach')),
        'reach': (opening(at('reach'), at('held')), at('held')),
        'held': (at('held'), following - 0.5),
    }
    parts, chain, elapsed, table = [], [], 0.0, {}
    for number, (name, (start, end)) in enumerate(spans.items()):
        frames = round((end - start) * FPS)
        parts.append(f'[0:v]fps={FPS},{SONG},trim=start={start:.4f},setpts=PTS-STARTPTS,trim=end_frame={frames},tpad=stop_mode=clone:stop={SPARE}[v{number}]')
        chain.append(f'[v{number}]')
        table[name] = [round(elapsed, 4), round(elapsed + frames / FPS, 4)]
        elapsed += (frames + SPARE) / FPS
    joined = work / f'song-{index}.mov'
    ffmpeg('-i', take, '-filter_complex', ';'.join(parts) + ';' + ''.join(chain) + f'concat=n={len(chain)}', '-c:v', 'prores_ks', '-profile:v', 4, '-pix_fmt', 'yuva444p10le', joined)
    encode(joined, f'song-{index}', [s for s, _ in table.values()], EDGE)
    if index == 1:
        still(joined, table['rest'][0] + 0.5, 'song-1-rest', EDGE)
    return index, table

def clip(name, shots, phone, still_at):
    plan = phone if phone else shots
    width, height = (1320, 840) if phone else (2280, 1080)
    file = f'{name}-phone' if phone else name
    spec = work / f'{file}.json'
    spec.write_text(json.dumps({'width': width, 'height': height, 'scale': 2 if name == 'speakers' else 4, 'fade': 0.0001, 'shots': [plan], 'pointer': None if name == 'wake' else json.loads((takes / f'{name}.pointer.json').read_text())}))
    out = work / f'{file}.mov'
    subprocess.run([str(camera), str(takes / f'{name}.mov'), str(spec), str(out)], check=True)
    encode(out, file, [0], EDGE)
    still(out, still_at, f'{file}-still', EDGE)

def hold(start, end, width):
    return {'from': start, 'to': end, 'speed': 1.0, 'keys': [dict(t=t, x=0, y=0, w=width) for t in (start, end)]}

def push(marks, start, end, close):
    inside, left = marks['inside'], marks['left']
    times = ((start, 1), (inside - 0.2, 1), (inside + 1.5, close), (left - 0.7, close), (left + 1.0, 1), (end, 1))
    return [[round(t - start, 2), zoom] for t, zoom in times]

def title_first(marks, start, end):
    inside, left = marks['inside'], marks['left']
    times = ((start, 1.45), (inside - 1.5, 1.45), (inside + 0.1, 1.08), (left - 0.6, 1.08), (left + 1.1, 1.45), (end, 1.45))
    return [[round(t - start, 2), zoom] for t, zoom in times]

WIDE, PHONE = 760, 440
plans = {
    'jump': lambda m: (m['start'], m['end'], PHONE, m['dropped'] - 0.1, push(m, m['start'], m['end'], 1.14)),
    'loudness': lambda m: (m['start'], m['end'], PHONE, m['dropped'] - 0.1, push(m, m['start'], m['end'], 1.14)),
    'speakers': lambda m: (m['start'], m['end'], 680, m['pick'] + 1.1, push(m, m['start'], m['end'], 1.1)),
    'quiet': lambda m: (m['start'], m['end'], PHONE, m['inside'] + 1.5, push(m, m['start'], m['end'], 1.45)),
    'drawn': lambda m: (m['start'], m['gone'], PHONE, m['start'] + 3.5, title_first(m, m['start'], m['gone'])),
    'wake': lambda m: (m['asked'], m['end'], PHONE, m['end'] - 0.2, [[0, 1.3], [round(m['end'] - m['asked'], 2), 1.3]]),
}

media.mkdir(parents=True, exist_ok=True)
work.mkdir(parents=True, exist_ok=True)
wanted = sys.argv[2:] or ['songs', *plans]
index_file = site / 'src' / 'data' / 'footage.json'
index = json.loads(index_file.read_text())
with concurrent.futures.ThreadPoolExecutor(5) as pool:
    jobs = []
    for name in plans:
        if name not in wanted:
            continue
        marks = json.loads((takes / f'{name}.json').read_text())
        start, end, phone, still_at, zooms = plans[name](marks)
        still_at = round(still_at - start, 2)
        index['zooms'][name] = zooms
        jobs += [pool.submit(clip, name, hold(start, end, WIDE), None, still_at), pool.submit(clip, name, None, hold(start, end, phone), still_at)]
    if 'songs' in wanted:
        songs = []
        for take in sorted(takes.glob('hero-*.mov')):
            marks = json.loads(take.with_suffix('.json').read_text())
            heights, shows = card_heights(take), cover_shows(take)
            numbers = sorted(int(mark.split('.')[0]) for mark in marks if mark.endswith('.arrive'))
            songs += [pool.submit(song, number, take, marks, heights, shows) for number in numbers]
        table = dict(job.result() for job in songs)
        index['songs'] = [table[number] for number in sorted(table)]
    for job in jobs:
        job.result()
index_file.write_text(json.dumps(index, indent=1) + '\n')

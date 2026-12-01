"""Original TaskFlow vector animations. No remote images or fonts required."""
import json
from pathlib import Path

ROOT = Path(__file__).parent
BLUE = [0.145, 0.388, 0.922, 1]
TEAL = [0.051, 0.580, 0.533, 1]
VIOLET = [0.486, 0.227, 0.929, 1]
WHITE = [1, 1, 1, 1]
PALE = [0.86, 0.91, 0.99, 1]
INK = [0.15, 0.23, 0.40, 1]

def prop(value):
    return {'a': 0, 'k': value}

def animated(values):
    frames = []
    for t, value in values:
        frames.append({'t': t, 's': value, 'i': {'x': [0.67], 'y': [1]},
                       'o': {'x': [0.33], 'y': [0]}})
    return {'a': 1, 'k': frames}

def fill(color):
    return {'ty': 'fl', 'c': prop(color), 'o': prop(100), 'r': 1}

def rect(x, y, w, h, color, radius=10):
    return {'ty': 'gr', 'it': [
        {'ty': 'rc', 'p': prop([x, y]), 's': prop([w, h]), 'r': prop(radius)},
        fill(color), transform(),
    ]}

def circle(x, y, r, color):
    return {'ty': 'gr', 'it': [
        {'ty': 'el', 'p': prop([x, y]), 's': prop([r * 2, r * 2])},
        fill(color), transform(),
    ]}

def line(points, color, width=5):
    return {'ty': 'gr', 'it': [
        {'ty': 'sh', 'ks': prop({'i': [[0, 0] for _ in points],
          'o': [[0, 0] for _ in points], 'v': points, 'c': False})},
        {'ty': 'st', 'c': prop(color), 'o': prop(100), 'w': prop(width), 'lc': 2, 'lj': 2},
        transform(),
    ]}

def transform():
    return {'ty': 'tr', 'p': prop([0, 0]), 'a': prop([0, 0]),
            's': prop([100, 100]), 'r': prop(0), 'o': prop(100)}

def layer(name, shapes, drift=0, scale=False):
    return {'ddd': 0, 'ind': 1, 'ty': 4, 'nm': name, 'sr': 1,
        'ks': {'o': prop(100), 'r': prop(0), 'a': prop([200, 200, 0]),
          'p': animated([(0, [200, 200, 0]), (60, [200, 200-drift, 0]), (120, [200, 200, 0])]),
          's': animated([(0, [100,100,100]), (60, [108,108,100]), (120, [100,100,100])]) if scale else prop([100,100,100])},
        'shapes': shapes, 'ip': 0, 'op': 120, 'st': 0, 'bm': 0}

def save(name, layers):
    for i, item in enumerate(layers):
        item['ind'] = i + 1
    doc = {'v': '5.7.4', 'fr': 30, 'ip': 0, 'op': 120, 'w': 400, 'h': 400,
           'nm': name, 'ddd': 0, 'assets': [], 'layers': layers}
    (ROOT / f'taskflow_{name}.json').write_text(json.dumps(doc, separators=(',', ':')), encoding='utf-8')

# Foreground layers are listed first. Every frame is useful as a reduced-motion still.
save('tasks', [
    layer('Completion badge', [circle(294, 285, 35, TEAL), line([[279,285],[290,296],[310,274]],WHITE,6)], 10),
    layer('Task card', [rect(194,201,218,242,WHITE,24), rect(165,109,110,10,INK,5),
        rect(146,130,72,6,PALE,3)] + [shape for i in range(3) for shape in [
          rect(116,170+i*48,24,24,BLUE if i == 0 else PALE,8),
          rect(199,165+i*48,106,8,INK if i == 0 else PALE,4),
          rect(184,181+i*48,76,6,PALE,3)]] + [line([[110,169],[115,174],[123,165]],WHITE,3)], 6),
    layer('Back card', [rect(215,215,225,245,[0.68,0.79,0.97,1],24)], -3),
    layer('Orbit', [circle(70,111,8,TEAL),circle(333,192,6,BLUE),circle(90,314,5,PALE)], -8),
])

calendar = [rect(200,207,246,238,WHITE,24),rect(200,112,246,52,TEAL,20),
            rect(146,86,9,30,INK,4),rect(254,86,9,30,INK,4),rect(200,114,92,7,WHITE,3)]
for row in range(3):
    for col in range(5):
        x,y = 112+col*44, 171+row*48
        calendar += [rect(x,y,29,29,TEAL if (row,col)==(1,2) else PALE,9)]
calendar += [line([[193,219],[199,225],[208,213]],WHITE,3)]
save('calendar', [
    layer('Time badge', [circle(302,294,36,BLUE),circle(302,294,24,WHITE),
      line([[302,279],[302,294],[313,300]],BLUE,4)], 10),
    layer('Calendar',calendar,5),
    layer('Orbit',[circle(61,168,7,TEAL),circle(335,94,6,BLUE),circle(85,312,5,TEAL)],-7),
])

save('habits', [
    layer('Spark', [line([[300,79],[300,103]],VIOLET,4),line([[288,91],[312,91]],VIOLET,4)],8,True),
    layer('Habit card', [rect(200,213,256,220,WHITE,24),circle(200,148,32,VIOLET),
       line([[187,148],[197,158],[215,138]],WHITE,5),rect(200,198,118,9,INK,4)] +
       [circle(104+i*32,237,10,TEAL if i<4 else PALE) for i in range(7)] +
       [rect(200,275,185,9,PALE,4),rect(161,275,108,9,VIOLET,4)],6),
    layer('Back card',[rect(210,225,262,220,[0.88,0.84,0.98,1],24)],-3),
    layer('Orbit',[circle(63,107,8,TEAL),circle(334,238,5,VIOLET),circle(75,321,5,BLUE)],-8),
])
print('Created three original, self-contained Lottie animations.')

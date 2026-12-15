"""Most common body colour on the front of the pet in a 240x240 raw rgb24 frame."""
import sys, collections
b = open(sys.argv[1], 'rb').read(); W = 240
c = collections.Counter()
for y in range(95, 150, 2):
    for x in range(95, 150, 2):
        i = (y * W + x) * 3; r, g, bl = b[i], b[i+1], b[i+2]
        if r > g + 25 and r > bl + 25: c[(r // 8 * 8, g // 8 * 8, bl // 8 * 8)] += 1
(r, g, bl), n = c.most_common(1)[0]
print('body ~ #%02X%02X%02X  (target #FF7A59)' % (r, g, bl))

# Goj room pictures in layers, so the room can move

In this zip are my four finished room backgrounds (GojCloudRoomMorning, Day, Sunset, Night; each 1206 x 2400 px) and Home-now.png, a screenshot of them in the app. I want to animate the room in the app: the lantern swings, clouds drift past the window, the clock shows the real time, the star jar shakes when tapped. For that I need each picture split into layers.

Please make, for each of the four times of day, these five PNG files. Every file is 1206 x 2400 px, and every part stays exactly where it is in the finished picture, so that stacking the layers in the order below gives back the finished picture pixel for pixel (apart from the clock's hands).

1. `GojRoom<Time>Base.png` (no transparency): the room with these things taken out and the wall, glass or floor behind them filled in cleanly:
   - the cat lantern and the tiny star under it (keep the long cord, the small stars clipped to it, the round glow and the light cone);
   - the clouds seen through the round window's glass (keep the glass's sky colour, the sun or moon, the night stars and the shine marks);
   - the whole window frame (see layer 3);
   - the alarm clock's two hands (keep the clock and its face);
   - the star jar on the floor at the right.
2. `GojRoom<Time>Clouds.png` (transparent): only the clouds that are seen through the window's glass, in place. Please make this cloud band three times as wide as the glass, running on to the left and right with more clouds of the same kind, so I can slide it sideways behind the frame. I will cut it to the round glass myself.
3. `GojRoom<Time>Window.png` (transparent): the window's frame only: the round ring, the cross bars, the knob, the pink cloud sitting on top and the sill. The glass area is transparent.
4. `GojRoom<Time>Lantern.png` (transparent): only the cat lantern with the tiny star under it, without the cord and without the glow.
5. `GojRoom<Time>Jar.png` (transparent): only the star jar, without its shadow (leave the shadow in the base).

That is 20 files, named with Morning, Day, Sunset, Night in place of <Time>.

Also add one text file, `layers.txt`, with these numbers in pixels of the 1206 x 2400 picture:
- the centre and radius of the window's round glass;
- the centre of the alarm clock's face, the length of its long hand and of its short hand, and the hands' colour and thickness;
- the point where the cord meets the top of the lantern.

Rules:
- Same drawing style, line weight and colours. Do not redraw, move, scale or recolour anything; only separate it.
- No new objects, no text in the pictures.
- Send everything back in one zip.
